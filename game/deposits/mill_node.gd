class_name MillNode
extends Node3D
## Le moulin à vent d'un champ de nourriture, à côté de la maison, dans la même
## clôture. Chaque niveau a son modèle.

## Ses ailes regardent le joueur, un peu de côté.
const TURN: float = PI / 4.0 - 0.35

var _faction: int = -1
var _level: int = 0


func show_mill(faction: int, level: int) -> void:
	if faction == _faction and level == _level:
		return
	_faction = faction
	_level = level
	rotation.y = TURN
	for old: Node in get_children():
		old.queue_free()
	var model: Node3D = FactionModels.create(FarmhouseModels.mill_scene(faction, level))
	model.scale = Vector3.ONE * ModelScale.BUILDING
	add_child(model)
	TownLife.animate(model, faction, ModelScale.BUILDING)


func level() -> int:
	return _level
