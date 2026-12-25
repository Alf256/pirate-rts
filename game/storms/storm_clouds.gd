class_name StormClouds
extends MeshInstance3D
## Bancs de nuages d'une tempête. Ils s'ouvrent devant les navires que le joueur voit.

## Comme dans storm_clouds.gdshader.
const MOST_SHIPS: int = 32
## Part de l'ouverture gagnée ou perdue en une seconde.
const PARTING: float = 1.5


class Opening:
	extends RefCounted
	var place: Vector2
	var share: float = 0.0
	var wanted: float = 1.0


## Par navire.
var _openings: Dictionary[int, Opening] = {}

@onready var _material: ShaderMaterial = material_override


func gather(seed_number: int) -> void:
	set_instance_shader_parameter(&"seed", float(seed_number % 1024) * 0.137)


## Un éclair tombe à cet endroit, en part du rayon.
func light(place: Vector2) -> void:
	set_instance_shader_parameter(&"strike", place / scale.x)


## Les nuages s'ouvrent devant ces navires, donnés par leur position sur la carte.
func part_over(ships: Dictionary[int, Vector2]) -> void:
	for ship_id: int in _openings:
		_openings[ship_id].wanted = 0.0
	for ship_id: int in ships:
		if not _openings.has(ship_id):
			_openings[ship_id] = Opening.new()
		_openings[ship_id].place = ships[ship_id]
		_openings[ship_id].wanted = 1.0


func drift(delta: float) -> void:
	var places := PackedVector3Array()
	for ship_id: int in _openings.keys():
		var opening: Opening = _openings[ship_id]
		opening.share = move_toward(opening.share, opening.wanted, PARTING * delta)
		if opening.share == 0.0 and opening.wanted == 0.0:
			_openings.erase(ship_id)
		elif places.size() < MOST_SHIPS:
			places.append(Vector3(opening.place.x, opening.place.y, opening.share))
	_material.set_shader_parameter(&"ship_count", places.size())
	if not places.is_empty():
		places.resize(MOST_SHIPS)
		_material.set_shader_parameter(&"ships", places)
