class_name RaftModel
extends Node3D
## Radeau du navire amiral : des troncs liés, un mât et une voile de fortune. La proue
## est vers +X, dans les unités des modèles de navires.

const LOG_COLOR: Color = Color(0.5, 0.33, 0.18)
const BEAM_COLOR: Color = Color(0.36, 0.23, 0.13)
const SAIL_COLOR: Color = Color(0.86, 0.79, 0.62)
const LOG_COUNT: int = 6
const LOG_RADIUS: float = 0.34


func _init() -> void:
	for index: int in LOG_COUNT:
		var side: float = (index - (LOG_COUNT - 1) / 2.0) * LOG_RADIUS * 2.0
		var length: float = 6.4 + 0.5 * sin(index * 2.4)
		_log(Vector3(0.1 * cos(index * 3.0), 0.25, side), Vector3(0, 0, PI / 2.0), length, LOG_RADIUS, LOG_COLOR)
	for along: float in [-2.2, 0.2, 2.2]:
		_log(Vector3(along, 0.62, 0), Vector3(PI / 2.0, 0, 0), 4.2, 0.14, BEAM_COLOR)
	_log(Vector3(0.6, 2.9, 0), Vector3.ZERO, 5.0, 0.12, BEAM_COLOR)
	_log(Vector3(0.6, 4.7, 0), Vector3(PI / 2.0, 0, 0), 3.4, 0.09, BEAM_COLOR)
	var sail := QuadMesh.new()
	sail.size = Vector2(3.0, 2.7)
	_part(sail, Vector3(0.72, 3.3, 0), Vector3(0, PI / 2.0, 0.05), SAIL_COLOR)
	var barrel := CylinderMesh.new()
	barrel.top_radius = 0.42
	barrel.bottom_radius = 0.42
	barrel.height = 1.0
	_part(barrel, Vector3(-1.8, 1.2, 0.7), Vector3.ZERO, LOG_COLOR.lightened(0.12))


func _log(place: Vector3, turn: Vector3, length: float, radius: float, color: Color) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 10
	mesh.rings = 1
	_part(mesh, place, turn, color)


func _part(mesh: Mesh, place: Vector3, turn: Vector3, color: Color) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = place
	part.rotation = turn
	add_child(part)
