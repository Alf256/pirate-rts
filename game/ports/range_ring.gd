class_name RangeRing
extends MeshInstance3D
## Cercle qui montre la portée d'un port, au ras de l'eau ou posé sur le relief.

const WIDTH: float = 0.5
## Sur le relief : pas du tour, et hauteur au-dessus du sol.
const STEPS: int = 240
const LIFT: float = 0.5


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
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for step: int in STEPS + 1:
		var direction := Vector2.from_angle(TAU * step / STEPS)
		for distance: float in [radius - WIDTH, radius]:
			var offset: Vector2 = direction * distance
			var height: float = maxf(ground.call(center + offset) as float, 0.0) + LIFT
			tool.add_vertex(MapSpace.to_scene(offset) + Vector3.UP * height)
	tool.set_material(_paint(color))
	mesh = tool.commit()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _paint(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = color
	return material
