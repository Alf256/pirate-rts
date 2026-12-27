class_name MillNode
extends Node3D
## Le moulin à vent d'un champ de nourriture, ou l'indigoterie d'une carrière, à côté de la
## maison, dans la même clôture. Chaque niveau a son modèle.

## Ses ailes regardent le joueur, un peu de côté.
const TURN: float = PI / 4.0 - 0.35

var _faction: int = -1
var _level: int = 0


## `goods` : ressource du gisement. `outward` : vers le fond de la cour.
func show_mill(goods: int, faction: int, level: int, outward: Vector2) -> void:
	if faction == _faction and level == _level:
		return
	_faction = faction
	_level = level
	rotation.y = TURN if goods == Goods.FOOD else _along_yard(outward)
	for old: Node in get_children():
		old.queue_free()
	var model: Node3D = FactionModels.create(
		FarmhouseModels.mill_scene(faction, level) if goods == Goods.FOOD
		else FarmhouseModels.indigo_scene(level)
	)
	var size: float = ModelScale.MILL if goods == Goods.FOOD else ModelScale.BUILDING
	model.scale = Vector3.ONE * size
	add_child(model)
	TownLife.animate(model, faction, size)


## Ses bassins suivent la clôture, du côté qui les montre le mieux au joueur.
func _along_yard(outward: Vector2) -> float:
	return wrapf(atan2(-outward.x, -outward.y), -PI / 4.0, PI / 4.0)


func level() -> int:
	return _level
