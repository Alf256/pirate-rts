class_name FarmhouseNode
extends Node3D
## La maison d'une exploitation, avec ses gens. Elle grandit avec son niveau.

var _faction: int = -1
var _level: int = 0


func show_house(faction: int, level: int) -> void:
	if faction == _faction and level == _level:
		return
	_faction = faction
	_level = level
	for old: Node in get_children():
		old.queue_free()
	var model: Node3D = FactionModels.create(FactionModels.building_scene(Building.HOUSE, faction))
	model.scale = Vector3.ONE * ModelScale.BUILDING
	model.rotation.y = MapSpace.to_yaw(Doorway.FRONT)
	add_child(model)
	for reached: int in range(2, level + 1):
		var detail: Node3D = FactionModels.create(
			FactionModels.UPGRADES[Building.HOUSE][reached - 2]
		)
		detail.name = "Level%d" % reached
		model.add_child(detail)
		LanternGlow.light(detail, ModelScale.BUILDING)
	TownLife.animate(model, faction, ModelScale.BUILDING)
	LanternGlow.light(model, ModelScale.BUILDING)
	NightLamp.hang(model)


func level() -> int:
	return _level
