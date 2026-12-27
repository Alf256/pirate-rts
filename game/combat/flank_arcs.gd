class_name FlankArcs
extends MeshInstance3D
## Les deux arcs où tirent les flancs d'un navire, au ras de l'eau, la proue vers +X. Ce qu'ils
## laissent, devant la proue et derrière la poupe, est un angle mort.

const WIDTH: float = 0.35
const STEPS: int = 32
## Part de l'opacité du bord que garde le fond.
const FILL: float = 0.2
## Le trait des côtés commence hors de la coque.
const CLEARANCE: float = 0.2


func show_arcs(radius: float, arc: float, color: Color) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-PI / 2.0, PI / 2.0]:
		_draw(tool, side, radius, arc / 2.0, color)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(material)
	mesh = tool.commit()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _draw(tool: SurfaceTool, side: float, radius: float, half: float, color: Color) -> void:
	for step: int in STEPS:
		var from := Vector2.from_angle(side + lerpf(-half, half, float(step) / STEPS))
		var to := Vector2.from_angle(side + lerpf(-half, half, float(step + 1) / STEPS))
		var inner: float = radius - WIDTH
		_quad(
			tool, [from * inner * CLEARANCE, to * inner * CLEARANCE, to * inner, from * inner],
			Color(color, color.a * FILL)
		)
		_quad(tool, [from * inner, to * inner, to * radius, from * radius], color)
	for end: float in [-half, half]:
		var way := Vector2.from_angle(side + end)
		var aside: Vector2 = way.orthogonal() * WIDTH / 2.0
		var start: Vector2 = way * radius * CLEARANCE
		_quad(tool, [start - aside, start + aside, way * radius + aside, way * radius - aside], color)


static func _quad(tool: SurfaceTool, corners: Array[Vector2], color: Color) -> void:
	tool.set_color(color)
	for index: int in [0, 1, 2, 0, 2, 3]:
		tool.add_vertex(MapSpace.to_scene(corners[index]))
