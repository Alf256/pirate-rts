extends RefCounted
## Outils communs des petits films : caméra, bêtes, fumée, repère de l'écran.
const Actor = preload("/home/user/scratch/actor.gd")
var scene: MatchScene; var cam: MatchCamera; var origin: Vector2
const RIGHT := Vector2(0.7071, -0.7071)
const DOWN := Vector2(0.7071, 0.7071)
func at(r: float, d: float) -> Vector2: return origin + RIGHT * r + DOWN * d
func up(p: Vector2) -> Vector3: return MapSpace.to_scene(p) + Vector3.UP * maxf(scene._map_display.surface_height(p), 0.0)
func look(p: Vector2, size: float) -> void:
	var f: Vector3 = -cam.global_basis.z
	cam.look_at_map(p + Vector2(f.x, f.z) * up(p).y / -f.y); cam.size = size; cam._wanted_size = size
func mesh(path: String) -> MeshInstance3D:
	var m: MeshInstance3D = (load(path) as PackedScene).instantiate().find_children("*", "MeshInstance3D", true, false)[0]
	m.owner = null; m.get_parent().remove_child(m); return m
func puff(name: String, place: Vector3, size: float, color: Variant = null, amount: int = 0) -> void:
	var b: CPUParticles3D = (load("res://game/combat/%s.tscn" % name) as PackedScene).instantiate()
	b.scale = Vector3.ONE * size
	if color != null: b.color = color
	if amount > 0: b.amount = amount
	scene.add_child(b); b.global_position = place; b.emitting = true
var _clouds: Array = []
## Petite fumée douce : des images rondes qui gonflent, dérivent et pâlissent.
func smoke(place: Vector3, way: Vector3, count: int, size: float, life: float, color: Color) -> void:
	for i: int in count:
		var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 0.75)); g.set_color(1, Color(1, 1, 1, 0)); g.add_point(0.45, Color(1, 1, 1, 0.42))
		var x := GradientTexture2D.new(); x.gradient = g; x.fill = GradientTexture2D.FILL_RADIAL; x.fill_from = Vector2(0.5, 0.5); x.fill_to = Vector2(1.0, 0.5)
		var m := StandardMaterial3D.new(); m.albedo_texture = x; m.albedo_color = color; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.billboard_keep_scale = true
		var q := MeshInstance3D.new(); q.mesh = QuadMesh.new(); q.material_override = m; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; scene.add_child(q); q.global_position = place + way * 0.05 * i
		_clouds.append([q, way * randf_range(0.2, 1.1) + Vector3(randf_range(-0.1, 0.1), randf_range(0.05, 0.22), randf_range(-0.1, 0.1)), size * randf_range(0.7, 1.2), life * randf_range(0.7, 1.0), 0.0, color])
func drift(dt: float) -> void:
	for c: Array in _clouds:
		c[4] += dt; var k: float = c[4] / c[3]; var q: MeshInstance3D = c[0]
		q.visible = k < 1.0
		if k >= 1.0: continue
		c[1] = (c[1] as Vector3).lerp(Vector3(0.05, 0.1, 0.02), 1.0 - exp(-3.0 * dt)); q.global_position += c[1] * dt
		q.scale = Vector3.ONE * (c[2] as float) * lerpf(0.5, 2.2, sqrt(k))
		var m: StandardMaterial3D = q.material_override; m.albedo_color.a = (c[5] as Color).a * (1.0 - k)
func paint(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = color; m.roughness = 0.95; return m
func rod(radius: float, length: float, color: Color) -> MeshInstance3D:
	var c := CylinderMesh.new(); c.top_radius = radius; c.bottom_radius = radius; c.height = length; c.radial_segments = 10
	var m := MeshInstance3D.new(); m.mesh = c; m.material_override = paint(color); scene.add_child(m); return m
## Une bête sculptée, avec son pas.
class Beast:
	extends RefCounted
	var body: MeshInstance3D; var place: Vector2; var yaw: float = 0.0; var size: float
	var stride: float = 0.0; var pace: float = 0.0; var graze: float = 0.0; var dead: float = 0.0; var girth: float
	func to(p: Vector2, speed: float, dt: float) -> void:
		var d: float = place.distance_to(p)
		var wanted: float = 0.0
		if d > 0.03:
			yaw = lerp_angle(yaw, -place.angle_to_point(p), 1.0 - exp(-9.0 * dt)); place = place.move_toward(p, speed * dt); wanted = clampf(speed / 1.2, 0.5, 1.6)
			stride += speed * dt / size * 4.2
		pace = lerpf(pace, wanted, 1.0 - exp(-10.0 * dt))
	func show(stage: Object, dt: float) -> void:
		var hop: float = sin(minf(dead, 1.0) * PI) * 0.12
		var fall: float = ease(minf(dead, 1.0), 2.0)
		var ground: Vector3 = stage.up(place)
		body.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, fall * PI * 0.47) * Basis.from_scale(Vector3.ONE * size), ground + Vector3.UP * (hop + fall * girth * size))
		body.set_instance_shader_parameter(&"pace", pace * (1.0 - fall)); body.set_instance_shader_parameter(&"stride", stride); body.set_instance_shader_parameter(&"graze", graze * (1.0 - fall))
func beast(kind: String, size: float, leg: float, neck: float, girth: float, p: Vector2, yaw: float) -> Beast:
	var b := Beast.new(); b.body = mesh("res://assets/models/deer.glb" if kind == "deer" else "res://assets/essai/b_%s.glb" % kind); b.size = size; b.girth = girth; b.place = p; b.yaw = yaw
	var m := ShaderMaterial.new(); m.shader = load("res://assets/essai/beast.gdshader"); if kind == "deer": m.set_shader_parameter(&"has_skin", true); m.set_shader_parameter(&"skin", (b.body.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture)
	b.body.material_override = m; scene.add_child(b.body)
	b.body.set_instance_shader_parameter(&"leg_height", leg); b.body.set_instance_shader_parameter(&"neck", neck)
	return b
