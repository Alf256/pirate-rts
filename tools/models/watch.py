"""Montre de la minimap : boîtier, lunette de boussole, points cardinaux, aiguille du vent et
cadran du jour et de la nuit, dans le style de chaque camp.

`python tools/models/watch.py dossier_de_sortie dossier_des_images studio.hdr`, avec `bpy`,
`numpy` et `pillow`. Le dossier des images contient `french.png`, `spanish.png` et `pirate.png`,
dessinées par ChatGPT pour Alf : leurs armoiries sont gardées. `studio.hdr` est Studio Small 09
de Poly Haven (CC0). Un quatrième argument ne refait que les pièces nommées, `french_case` par
exemple.
"""

import math
import sys
from pathlib import Path

import bpy
import numpy as np
from PIL import Image, ImageFilter

# Une unité : le rayon du boîtier. `Minimap` et `DayDial` reprennent ces mesures.
HOLE = 0.735
RING = (0.735, 0.83)
ENAMEL = (0.83, 0.94)
SPAN = 2.5
# Milieu du boîtier dans l'image, depuis le haut.
MIDDLE_Y = 1.44
DIAL = 0.26
DIAL_AT = (1.13 * math.cos(math.radians(142)), 1.13 * math.sin(math.radians(142)))
SIZE = 768

CAMPS = {
    "french": dict(metal=(1.0, 0.6, 0.19), dark=(0.42, 0.18, 0.06), enamel=(0.008, 0.03, 0.27)),
    "spanish": dict(metal=(1.0, 0.52, 0.17), dark=(0.3, 0.12, 0.05), enamel=(0.27, 0.008, 0.012)),
    "pirate": dict(metal=(0.82, 0.47, 0.16), dark=(0.055, 0.05, 0.048), enamel=(0.004, 0.09, 0.085)),
}
LETTERS = {"n": "N", "e": "E", "s": "S", "o": "O"}
FONT = "assets/fonts/im_fell_english.woff2"


def reset(hdr):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 48
    scene.cycles.use_denoising = True
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    world = bpy.data.worlds.new("studio")
    world.use_nodes = True
    scene.world = world
    nodes, links = world.node_tree.nodes, world.node_tree.links
    sky = nodes.new("ShaderNodeTexEnvironment")
    sky.image = bpy.data.images.load(str(Path(hdr).resolve()))
    links.new(sky.outputs[0], nodes["Background"].inputs[0])
    nodes["Background"].inputs[1].default_value = 0.75
    # La lumière vient d'en haut à gauche, comme dans le jeu.
    sun = bpy.data.lights.new("sun", "AREA")
    sun.energy, sun.size, sun.color = 105, 1.8, (1.0, 0.86, 0.66)
    lamp = bpy.data.objects.new("sun", sun)
    lamp.location = (-2.4, 2.8, 2.6)
    lamp.rotation_euler = (math.radians(-47), math.radians(-32), 0)
    aim = lamp.constraints.new("TRACK_TO")
    target = bpy.data.objects.new("target", None)
    scene.collection.objects.link(target)
    aim.target, aim.track_axis, aim.up_axis = target, "TRACK_NEGATIVE_Z", "UP_Y"
    scene.collection.objects.link(lamp)
    return scene


def shoot(scene, path, center, span, size):
    eye = bpy.data.cameras.new("eye")
    eye.type, eye.ortho_scale = "ORTHO", span
    camera = bpy.data.objects.new("eye", eye)
    camera.location = (center[0], center[1], 6)
    scene.collection.objects.link(camera)
    scene.camera = camera
    scene.render.resolution_x = scene.render.resolution_y = size
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)


def material(name, color, metallic, roughness, bump=0.0, scale=30.0, coat=0.0, wear=None):
    """`wear` : couleur des creux et des taches, pour un métal qui a servi."""
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    nodes, links = made.node_tree.nodes, made.node_tree.links
    body = nodes["Principled BSDF"]
    body.inputs["Base Color"].default_value = (*color, 1)
    body.inputs["Metallic"].default_value = metallic
    body.inputs["Roughness"].default_value = roughness
    body.inputs["Coat Weight"].default_value = coat
    body.inputs["Coat Roughness"].default_value = 0.08
    noise = nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = scale
    noise.inputs["Detail"].default_value = 6
    place = nodes.new("ShaderNodeTexCoord")
    links.new(place.outputs["Object"], noise.inputs["Vector"])
    if bump:
        dent = nodes.new("ShaderNodeBump")
        dent.inputs["Strength"].default_value = bump
        dent.inputs["Distance"].default_value = 0.01
        links.new(noise.outputs["Fac"], dent.inputs["Height"])
        links.new(dent.outputs["Normal"], body.inputs["Normal"])
    if wear:
        ramp = nodes.new("ShaderNodeValToRGB")
        ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[1].position = 0.36, 0.58
        ramp.color_ramp.elements[0].color = (*wear, 1)
        ramp.color_ramp.elements[1].color = (*color, 1)
        links.new(noise.outputs["Fac"], ramp.inputs["Fac"])
        links.new(ramp.outputs["Color"], body.inputs["Base Color"])
    return made


def guilloche(color, rays, strength=0.7):
    """Émail translucide sur un fond gravé de rayons, comme sur une montre ancienne."""
    made = material("enamel", color, 0.35, 0.3, coat=1.0)
    nodes, links = made.node_tree.nodes, made.node_tree.links
    place = nodes.new("ShaderNodeTexCoord")
    split = nodes.new("ShaderNodeSeparateXYZ")
    links.new(place.outputs["Object"], split.inputs[0])

    def math_node(kind, a, b=None):
        node = nodes.new("ShaderNodeMath")
        node.operation = kind
        for slot, value in enumerate((a, b)):
            if value is None:
                continue
            if isinstance(value, (int, float)):
                node.inputs[slot].default_value = value
            else:
                links.new(value, node.inputs[slot])
        return node.outputs[0]

    turn = math_node("ARCTAN2", split.outputs[1], split.outputs[0])
    out = math_node("SQRT", math_node("ADD", math_node("POWER", split.outputs[0], 2), math_node("POWER", split.outputs[1], 2)))
    wave = math_node("MULTIPLY", math_node("SINE", math_node("MULTIPLY", out, 110.0)), 0.6)
    line = math_node("ABSOLUTE", math_node("SINE", math_node("ADD", math_node("MULTIPLY", turn, rays / 2), wave)))
    dent = nodes.new("ShaderNodeBump")
    dent.inputs["Strength"].default_value = strength
    dent.inputs["Distance"].default_value = 0.012
    links.new(line, dent.inputs["Height"])
    links.new(dent.outputs["Normal"], nodes["Principled BSDF"].inputs["Normal"])
    shade = nodes.new("ShaderNodeMix")
    shade.data_type = "RGBA"
    shade.inputs["A"].default_value = (*[c * 0.55 for c in color], 1)
    shade.inputs["B"].default_value = (*[min(c * 1.7 + 0.012, 1) for c in color], 1)
    links.new(line, shade.inputs["Factor"])
    links.new(shade.outputs["Result"], nodes["Principled BSDF"].inputs["Base Color"])
    return made


def mesh(name, points, faces, stuff, smooth=True, at=(0, 0, 0)):
    data = bpy.data.meshes.new(name)
    data.from_pydata(points, [], faces)
    data.materials.append(stuff)
    for face in data.polygons:
        face.use_smooth = smooth
    data.update()
    made = bpy.data.objects.new(name, data)
    made.location = at
    bpy.context.scene.collection.objects.link(made)
    return made


def lathe(profile, stuff, at=(0, 0, 0), steps=256, ripple=0, depth=0.0):
    """Tourne un profil (rayon, hauteur). `ripple` : nombre de crans, `depth` : leur creux."""
    points, faces = [], []
    if ripple:
        steps = ripple * 6
    for step in range(steps):
        angle = 2 * math.pi * step / steps
        cut = depth * (0.5 - 0.5 * math.cos(ripple * angle)) if ripple else 0
        for radius, height in profile:
            r = radius - cut
            points.append((r * math.cos(angle), r * math.sin(angle), height))
    n = len(profile)
    for step in range(steps):
        for k in range(n - 1):
            a, b = step * n + k, (step + 1) % steps * n + k
            faces.append((a, b, b + 1, a + 1))
    return mesh("lathe", points, faces, stuff, at=at)


def bead(radius, height, thick, stuff, at=(0, 0, 0)):
    """Jonc rond."""
    turn = [(radius + thick * math.cos(a), height + thick * math.sin(a)) for a in np.linspace(math.pi, 0, 13)]
    return lathe(turn, stuff, at)


def cylinder(start, end, radius, stuff, ripple=0):
    bpy.ops.mesh.primitive_cylinder_add(vertices=max(48, ripple * 4), radius=radius, depth=math.dist(start, end))
    made = bpy.context.object
    if ripple:
        for point in made.data.vertices:
            angle = math.atan2(point.co.y, point.co.x)
            cut = 1 - 0.1 * (0.5 - 0.5 * math.cos(ripple * angle))
            point.co.x *= cut
            point.co.y *= cut
    edge = made.modifiers.new("edge", "BEVEL")
    edge.width, edge.segments = radius * 0.16, 3
    made.location = [(a + b) / 2 for a, b in zip(start, end)]
    way = [b - a for a, b in zip(start, end)]
    made.rotation_euler = (math.pi / 2, 0, math.atan2(way[1], way[0]) + math.pi / 2)
    made.data.materials.append(stuff)
    bpy.ops.object.shade_smooth_by_angle(angle=0.6)
    return made


def spike(length, width, height, stuff, at, turn, base=0.0):
    """Pointe à arête vive, vers +X avant de tourner."""
    points = [(-base, 0, 0), (0, width, 0), (length, 0, 0), (0, -width, 0), (0, 0, height)]
    made = mesh("spike", points, [(0, 4, 1), (1, 4, 2), (2, 4, 3), (3, 4, 0)], stuff, smooth=False, at=at)
    made.rotation_euler.z = turn
    return made


def letter(text, size, stuff, at, depth=0.006):
    curve = bpy.data.curves.new(text, "FONT")
    curve.body, curve.size, curve.extrude, curve.bevel_depth = text, size, depth, depth * 0.5
    curve.font = bpy.data.fonts.load(str(Path(FONT).resolve()))
    curve.align_x = "CENTER"
    made = bpy.data.objects.new(text, curve)
    bpy.context.scene.collection.objects.link(made)
    curve.materials.append(stuff)
    bpy.context.view_layer.update()
    corners = [made.bound_box[k] for k in (0, 6)]
    made.location = (
        at[0] - (corners[0][0] + corners[1][0]) / 2, at[1] - (corners[0][1] + corners[1][1]) / 2, at[2],
    )
    return made


def metals(camp):
    look = CAMPS[camp]
    gold = material("gold", look["metal"], 1.0, 0.24, 0.12, 9.0, wear=[c * 0.62 for c in look["metal"]])
    dark = material("dark", look["dark"], 1.0, 0.42, 0.35, 14.0, wear=[c * 0.4 for c in look["dark"]])
    return gold, dark


def case(scene, camp, path):
    gold, dark = metals(camp)
    enamel = guilloche(CAMPS[camp]["enamel"], 72)
    band = dark if camp == "pirate" else gold
    # Tranche cannelée, carrure bombée, gorge et anneau d'émail.
    lathe([(1.045, 0.0), (1.045, 0.05), (1.03, 0.075), (1.0, 0.08)], band, ripple=132, depth=0.014)
    lathe([(1.015, 0.07), (1.008, 0.1), (0.99, 0.12), (0.97, 0.118), (0.955, 0.1), (0.95, 0.07)], band)
    bead(0.948, 0.085, 0.011, gold)
    lathe([(0.94, 0.06), (0.885, 0.074), (0.83, 0.06)], enamel)
    for turn in range(0, 360, 15):
        if turn % 90 != 45:
            bump = 0.0125 if turn % 45 == 0 else 0.008
            place = (0.885 * math.cos(math.radians(turn)), 0.885 * math.sin(math.radians(turn)), 0.072)
            bpy.ops.mesh.primitive_uv_sphere_add(radius=bump, location=place, segments=24, ring_count=12)
            bpy.context.object.data.materials.append(gold)
            bpy.ops.object.shade_smooth()
    lathe([(0.836, 0.05), (0.832, 0.085), (0.822, 0.088), (0.815, 0.05)], gold)
    # Remontoir et bélière.
    cylinder((0, 1.0, 0.03), (0, 1.11, 0.03), 0.13, dark)
    cylinder((0, 1.075, 0.03), (0, 1.19, 0.03), 0.2, gold, ripple=30)
    cylinder((0, 1.18, 0.03), (0, 1.22, 0.03), 0.09, dark)
    bpy.ops.mesh.primitive_torus_add(
        major_radius=0.165, minor_radius=0.02, location=(0, 1.25, 0.03), major_segments=96, minor_segments=20
    )
    bow = bpy.context.object
    bow.scale = (1.35, 1.0, 1.0)
    bow.data.materials.append(gold)
    bpy.ops.object.shade_smooth()
    # Patte du petit cadran.
    way = math.atan2(DIAL_AT[1], DIAL_AT[0])
    for side in (-1, 1):
        a = way + side * 0.15
        cylinder(
            (0.97 * math.cos(a), 0.97 * math.sin(a), 0.03), (1.1 * math.cos(a), 1.1 * math.sin(a), 0.03), 0.035, dark
        )
    shoot(scene, path, (0, MIDDLE_Y - SPAN / 2), SPAN, SIZE)


def ring(scene, camp, path):
    """Lunette graduée, qui tourne avec la vue. Ses quatre pointes portent les lettres."""
    gold, _ = metals(camp)
    ivory = material("ivory", (0.86, 0.66, 0.36), 0.0, 0.45, 0.1, 22.0, coat=0.3, wear=(0.74, 0.5, 0.24))
    ink = material("ink", (0.035, 0.014, 0.006), 0.0, 0.6)
    lathe([(0.83, 0.05), (0.75, 0.056)], ivory)
    bead(0.742, 0.054, 0.0095, gold)
    for turn in range(0, 360, 5):
        long = 0.045 if turn % 15 == 0 else 0.026
        width = 0.0062 if turn % 15 == 0 else 0.0034
        a = math.radians(turn)
        out, side = np.array([math.cos(a), math.sin(a)]), np.array([-math.sin(a), math.cos(a)])
        corners = [out * 0.816 - side * width, out * 0.816 + side * width, out * (0.816 - long) + side * width, out * (0.816 - long) - side * width]
        mesh("tick", [(*c, 0.059) for c in corners], [(0, 1, 2, 3)], ink, smooth=False)
    for quarter in range(4):
        a = quarter * math.pi / 2
        at = (0.808 * math.cos(a), 0.808 * math.sin(a), 0.06)
        spike(0.15, 0.036, 0.034, gold, at, a + math.pi)
        spike(0.145, 0.036, 0.034, gold, at, a)
        spike(0.115, 0.026, 0.03, gold, at, a + math.pi / 2)
        spike(0.115, 0.026, 0.03, gold, at, a - math.pi / 2)
        b = a + math.pi / 4
        spike(0.05, 0.016, 0.018, gold, (0.8 * math.cos(b), 0.8 * math.sin(b), 0.058), b + math.pi, base=0.03)
    shoot(scene, path, (0, 0), 2.0, SIZE)


def cardinal(scene, camp, name, path):
    """Pastille d'un point cardinal, toujours droite. Le nord se distingue : ivoire et rouge."""
    gold, _ = metals(camp)
    enamel = material("enamel", CAMPS[camp]["enamel"], 0.2, 0.25, coat=1.0)
    ivory = material("ivory", (0.95, 0.8, 0.52), 0.0, 0.4, coat=0.5)
    lathe([(0.0001, 0.03), (0.07, 0.03)], ivory if name == "n" else enamel)
    lathe([(0.082, 0.0), (0.081, 0.036), (0.074, 0.044), (0.067, 0.036), (0.066, 0.02)], gold)
    ink = material("ink", (0.5, 0.008, 0.006), 0.0, 0.4)
    pale = material("pale", (1.0, 0.84, 0.52), 0.2, 0.4)
    letter(LETTERS[name], 0.135, ink if name == "n" else pale, (0, 0, 0.032))
    shoot(scene, path, (0, 0), 0.2, 128)


def hand(scene, camp, path):
    """Aiguille du vent, vers la droite : contrepoids en anneau et pointe de Breguet."""
    steel = material("steel", (0.72, 0.022, 0.012), 0.35, 0.4, coat=0.25)
    gold, _ = metals(camp)

    def bar(profile, height):
        """Barre symétrique, bombée : (x, demi-largeur)."""
        points, faces = [], []
        for x, half in profile:
            points += [(x, -half, 0), (x, 0, height), (x, half, 0)]
        for k in range(len(profile) - 1):
            a = k * 3
            faces += [(a, a + 3, a + 4, a + 1), (a + 1, a + 4, a + 5, a + 2)]
        mesh("bar", points, faces, steel, smooth=False)

    bar([(-0.34, 0.01), (0.0, 0.017), (0.36, 0.01)], 0.016)
    bar([(0.34, 0.0), (0.315, 0.062), (0.56, 0.0)], 0.026)
    bpy.ops.mesh.primitive_torus_add(
        major_radius=0.045, minor_radius=0.012, location=(-0.38, 0, 0.008), major_segments=64, minor_segments=16
    )
    bpy.context.object.data.materials.append(steel)
    bpy.ops.object.shade_smooth()
    lathe([(0.0001, 0.05), (0.02, 0.046), (0.034, 0.03), (0.036, 0.0)], gold)
    shoot(scene, path, (0, 0), 1.3, 384)


def dial(scene, camp, path):
    """Lunette du cadran du jour et de la nuit ; son ciel est peint par le jeu."""
    gold, dark = metals(camp)
    band = dark if camp == "pirate" else gold
    lathe([(0.26, 0.0), (0.26, 0.05), (0.25, 0.07), (0.243, 0.074)], band, ripple=60, depth=0.008)
    lathe([(0.246, 0.07), (0.24, 0.088), (0.228, 0.092), (0.216, 0.08), (0.212, 0.05)], gold)
    bead(0.208, 0.05, 0.006, dark)
    shoot(scene, path, (0, 0), 0.56, 256)


def sun(scene, camp, path):
    """Soleil gravé : un disque bombé, et des rayons droits et ondulés tour à tour."""
    gold = material("gold", (1.0, 0.6, 0.12), 0.75, 0.32, 0.1, 9.0, wear=(0.95, 0.42, 0.05))
    dome = [(0.5 * math.sin(a), 0.02 + 0.16 * math.cos(a)) for a in np.linspace(0.0002, math.pi / 2, 20)]
    lathe(dome, gold)
    bead(0.5, 0.03, 0.03, gold)
    for ray in range(16):
        turn = ray * math.pi / 8
        points, faces = [], []
        length, bend = (0.4, 0.0) if ray % 2 == 0 else (0.3, 0.045)
        for k in range(17):
            share = k / 16
            out, half = 0.56 + length * share, 0.085 * (1 - share) ** 0.8
            side = bend * math.sin(share * 2 * math.pi)
            points += [(out, side - half, 0), (out, side, 0.05 * (1 - share) + 0.004), (out, side + half, 0)]
            if k:
                a = (k - 1) * 3
                faces += [(a, a + 3, a + 4, a + 1), (a + 1, a + 4, a + 5, a + 2)]
        mesh("ray", points, faces, gold, smooth=False).rotation_euler.z = turn
    shoot(scene, path, (0, 0), 2.0, 256)


def moon(scene, camp, path):
    """Pleine lune d'ivoire, avec ses mers et ses cratères ; le jeu y pose l'ombre de la phase."""
    stone = material("stone", (0.93, 0.86, 0.7), 0.0, 0.6, 0.25, 7.0, wear=(0.6, 0.55, 0.46))
    shape = [(0.97 * math.sin(a), 0.25 * math.cos(a)) for a in np.linspace(0.0002, math.pi / 2, 24)]
    lathe(shape, stone)
    rim = material("rim", (1.0, 0.95, 0.82), 0.0, 0.5)
    floor = material("floor", (0.62, 0.57, 0.48), 0.0, 0.7)
    for x, y, r in (
        (-0.3, 0.42, 0.17), (0.34, 0.3, 0.2), (0.05, -0.12, 0.13), (-0.48, -0.1, 0.12), (0.38, -0.36, 0.14),
        (-0.12, -0.56, 0.17), (0.02, 0.68, 0.08), (0.64, -0.02, 0.07), (-0.68, 0.24, 0.07),
    ):
        height = 0.25 * math.sqrt(max(1 - (x * x + y * y) / 0.94, 0)) + 0.005
        bead(r, height, r * 0.13, rim, (x, y, 0))
        lathe([(0.0001, height + 0.004), (r, height + 0.004)], floor, (x, y, 0))
    shoot(scene, path, (0, 0), 2.0, 256)


def finished(path, shadow, offset=(3, 5), strength=150):
    """Ombre portée douce sous la pièce, puis WebP."""
    image = Image.open(path).convert("RGBA")
    if shadow:
        veil = Image.new("RGBA", image.size)
        veil.putalpha(image.getchannel("A").point(lambda a: a * strength // 255))
        moved = Image.new("RGBA", image.size)
        moved.paste(veil, offset)
        moved = moved.filter(ImageFilter.GaussianBlur(shadow))
        moved.alpha_composite(image)
        image = moved
    return image


# Armoiries dans le dessin d'origine : contour, puis milieu et largeur sur la montre.
ARMS = {
    "french": [(628, 0), (650, 40), (712, 66), (712, 128), (694, 140), (694, 208), (664, 246), (628, 262), (592, 246), (564, 208), (560, 140), (544, 128), (544, 66), (606, 40)],
    "spanish": [(628, 0), (648, 40), (710, 62), (710, 124), (704, 128), (704, 214), (672, 250), (628, 268), (584, 250), (551, 214), (551, 128), (546, 124), (546, 62), (608, 40)],
    "pirate": [(530, 68), (724, 68), (752, 84), (752, 104), (747, 112), (747, 190), (722, 246), (672, 280), (628, 292), (582, 280), (532, 246), (508, 190), (508, 112), (500, 104), (500, 84)],
}
ARMS_WIDTH = {"french": 0.29, "spanish": 0.29, "pirate": 0.36}
ARMS_BOTTOM = 0.835


def add_arms(image, camp, drawings):
    from PIL import ImageDraw

    source = Image.open(Path(drawings) / f"{camp}.png").convert("RGBA")
    mask = Image.new("L", source.size)
    ImageDraw.Draw(mask).polygon(ARMS[camp], fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(0.8))
    alpha = Image.fromarray(np.minimum(np.asarray(mask), np.asarray(source.getchannel("A"))))
    source.putalpha(alpha)
    arms = source.crop(mask.getbbox())
    unit = image.width / SPAN
    width = round(ARMS_WIDTH[camp] * unit)
    height = round(arms.height * width / arms.width)
    arms = arms.convert("RGBa").resize((width, height), Image.LANCZOS).convert("RGBA")
    at = (round((image.width - width) / 2), round((MIDDLE_Y - ARMS_BOTTOM) * unit - height))
    veil = Image.new("RGBA", image.size)
    shade = Image.new("RGBA", arms.size)
    shade.putalpha(arms.getchannel("A").point(lambda a: a * 190 // 255))
    veil.paste(shade, (at[0] + 2, at[1] + 5))
    image.alpha_composite(veil.filter(ImageFilter.GaussianBlur(4)))
    image.alpha_composite(arms, at)
    return image


def main(out, drawings, hdr, only=()):
    out = Path(out)
    out.mkdir(parents=True, exist_ok=True)
    raw = out / "raw.png"
    pieces = {"case": case, "ring": ring, "hand": hand, "dial": dial}
    pieces |= {name: None for name in LETTERS}
    for camp in CAMPS:
        for name, make in pieces.items():
            if only and f"{camp}_{name}" not in only:
                continue
            scene = reset(hdr)
            if make:
                make(scene, camp, raw)
            else:
                cardinal(scene, camp, name, raw)
            image = finished(raw, {"case": 5, "ring": 3, "hand": 3, "dial": 3}.get(name, 2))
            if name == "case":
                image = add_arms(image, camp, drawings)
            image.save(out / f"{camp}_{name}.webp", quality=92, method=6)
    for name, make in {"sun": sun, "moon": moon}.items():
        if not only or name in only:
            scene = reset(hdr)
            make(scene, None, raw)
            finished(raw, 0).save(out / f"{name}.webp", quality=92, method=6)
    raw.unlink(missing_ok=True)


if __name__ == "__main__":
    main(*sys.argv[1:4], only=sys.argv[4:])
