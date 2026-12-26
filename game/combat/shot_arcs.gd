class_name ShotArcs
extends MeshInstance3D
## Contour des deux arcs que couvre le tir large, un de chaque côté, quand il ne couvre pas
## tout le flanc. À tourner avec le navire, dont l'avant est vers +X.

const STEPS: int = 24
const SIDES: Array[float] = [-1.0, 1.0]


func show_arcs(radius: float, arc: float, color: Color, width: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in SIDES:
		var first: float = side * PI / 2.0 - arc / 2.0
		var before: Vector2 = Vector2.from_angle(first)
		for step: int in range(1, STEPS + 1):
			var next: Vector2 = Vector2.from_angle(first + arc * step / STEPS)
			_add_quad(tool, [
				before * (radius - width), before * radius, next * radius, next * (radius - width),
			])
			before = next
		# Les deux bords, du navire à la portée.
		for angle: float in [first, first + arc]:
			var along: Vector2 = Vector2.from_angle(angle)
			var half: Vector2 = along.orthogonal() * width / 2.0
			_add_quad(tool, [-half, half, along * radius + half, along * radius - half])
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = color
	tool.set_material(material)
	mesh = tool.commit()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add_quad(tool: SurfaceTool, corners: Array[Vector2]) -> void:
	for index: int in [0, 1, 2, 0, 2, 3]:
		tool.add_vertex(MapSpace.to_scene(corners[index]))
