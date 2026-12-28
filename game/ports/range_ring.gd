class_name RangeRing
extends MeshInstance3D
## Cercle qui montre la portée d'un port, au ras de l'eau ou posé sur le relief.

const WIDTH: float = 0.5
## Sur le relief : pas du tour, et hauteur au-dessus du sol.
const STEPS: int = 240
const LIFT: float = 0.5
const GROUND_WIDTH: float = 0.7
const INK: Color = Color(0.17, 0.13, 0.095)


func show_range(radius: float, color: Color, width: float = WIDTH) -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = radius - width
	ring.outer_radius = radius
	ring.rings = 96
	ring.ring_segments = 6
	ring.material = _paint(color)
	mesh = ring
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Le même cercle autour de ce point de la carte, qui suit le sol et reste sur l'eau en mer.
## `ground` : hauteur du sol en un point.
func show_on_ground(center: Vector2, radius: float, color: Color, ground: Callable) -> void:
	position = MapSpace.to_scene(center)
	mesh = ArrayMesh.new()
	# Un liseré d'encre : une ligne claire seule se perdrait sur le sable.
	_draw_line(center, radius, GROUND_WIDTH * 2.0, Color(INK, color.a), ground, 8)
	_draw_line(center, radius, GROUND_WIDTH, color, ground, 9)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _draw_line(
	center: Vector2, radius: float, width: float, color: Color, ground: Callable, priority: int
) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for step: int in STEPS + 1:
		var direction := Vector2.from_angle(TAU * step / STEPS)
		var height: float = maxf(ground.call(center + direction * radius) as float, 0.0) + LIFT
		for side: float in [-0.5, 0.5]:
			tool.add_vertex(
				MapSpace.to_scene(direction * (radius + side * width)) + Vector3.UP * height
			)
	var material: StandardMaterial3D = _paint(color)
	# Une colline n'en cache pas la suite, et le rendu peint ne l'efface pas.
	material.no_depth_test = true
	material.render_priority = priority
	tool.set_material(material)
	tool.commit(mesh as ArrayMesh)


static func _paint(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = color
	return material
