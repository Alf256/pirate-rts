class_name WreckModel
extends Node3D
## Navire couché, à moitié sous l'eau, entouré d'espars brisés et de tonneaux qui
## flottent.

const WOOD: Color = Color(0.4, 0.27, 0.16)
const ROLL: float = 1.15
const PITCH: float = 0.22
## Enfonce la coque : seul un flanc dépasse.
const DEPTH: float = -0.7
const BARRELS: Array[Vector3] = [
	Vector3(5.5, 0.1, 5.0), Vector3(-3.5, 0.1, 6.5), Vector3(1.5, 0.1, -6.0), Vector3(-7.0, 0.1, -3.0),
]
const SPARS: Array[Vector3] = [Vector3(3.0, 0.12, 7.5), Vector3(-6.0, 0.12, 3.5)]
const BOB: float = 0.14

var _barrels: Array[MeshInstance3D] = []
var _time: float = 0.0


static func create(type: int, faction: int) -> WreckModel:
	var wreck := WreckModel.new()
	var hull: Node3D = ShipModels.create(ShipModels.look_of(type, faction), faction)
	hull.rotation = Vector3(ROLL, 0.0, PITCH)
	hull.position.y = DEPTH
	wreck.add_child(hull)
	for place: Vector3 in BARRELS:
		wreck._barrels.append(wreck._float(place, 0.5, 1.2, Vector3(PI / 2.0, place.x, 0.0)))
	for place: Vector3 in SPARS:
		wreck._float(place, 0.13, 5.5, Vector3(PI / 2.0, place.z, 0.0))
	return wreck


func _process(delta: float) -> void:
	_time += delta
	for index: int in _barrels.size():
		_barrels[index].position.y = BARRELS[index].y + BOB * sin(_time * 1.7 + index * 2.0)


func _float(place: Vector3, radius: float, length: float, turn: Vector3) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 10
	mesh.rings = 1
	var material := StandardMaterial3D.new()
	material.albedo_color = WOOD
	material.roughness = 1.0
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = place
	part.rotation = turn
	add_child(part)
	return part
