class_name FarmhouseNode
extends Node3D
## La maison d'une exploitation, avec ses gens et ses dépendances. Elle grandit avec son
## niveau : chaque niveau a son propre modèle.

## La direction d'où le joueur regarde, sur la carte.
const VIEWER: Vector2 = Vector2(0.7071, 0.7071)
## En dessous, sa façade serait vue par la tranche.
const EDGE_ON: float = 0.35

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
	add_child(model)
	model.add_child(FactionModels.create(FarmhouseModels.trade_scene(goods, level)))
	model.add_child(FactionModels.create(ReserveModels.scene(faction, goods)))
	var mill: PackedScene = FarmhouseModels.mill_scene(faction, goods, level)
	if mill != null:
		model.add_child(FactionModels.create(mill))
	TownLife.animate(model, faction, ModelScale.BUILDING)
	LanternGlow.light(model, ModelScale.BUILDING)
	NightLamp.hang(model)


## D'équerre avec sa cour. Sa façade regarde l'exploitation, ou le joueur si elle lui
## tournait le dos.
func stand_in(yard: FarmYard) -> void:
	var front: Vector2 = -yard.outward
	if absf(front.dot(VIEWER)) < EDGE_ON:
		front = front.orthogonal()
	if front.dot(VIEWER) < 0.0:
		front = -front
	rotation.y = atan2(front.x, front.y)


func level() -> int:
	return _level
