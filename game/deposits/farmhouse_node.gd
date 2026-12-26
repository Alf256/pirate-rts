class_name FarmhouseNode
extends Node3D
## La maison d'une exploitation, avec ses gens et ses dépendances. Elle grandit avec son
## niveau : chaque niveau a son propre modèle.

## Sa cour s'ouvre vers le joueur.
const YAW: float = 0.5

var _faction: int = -1
var _level: int = 0


func show_house(faction: int, level: int, goods: int) -> void:
	if faction == _faction and level == _level:
		return
	_faction = faction
	_level = level
	for old: Node in get_children():
		old.queue_free()
	var model: Node3D = FactionModels.create(FarmhouseModels.house_scene(faction, level))
	model.scale = Vector3.ONE * ModelScale.BUILDING
	model.rotation.y = YAW
	add_child(model)
	model.add_child(FactionModels.create(FarmhouseModels.trade_scene(goods, level)))
	TownLife.animate(model, faction, ModelScale.BUILDING)
	LanternGlow.light(model, ModelScale.BUILDING)
	NightLamp.hang(model)


func level() -> int:
	return _level
