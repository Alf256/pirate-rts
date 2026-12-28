class_name FieldCrew
extends Node3D
## Une équipe dans les rangs d'un champ : elle le parcourt pendant la journée (`CropHarvest`) et
## rentre la nuit. C'est un décor.

const WORKERS_SCENE: PackedScene = preload("res://game/labourers/labourers_node.tscn")

var _harvest: CropHarvest
var _workers: LabourersNode
var _faction: int = -1
## Ce qu'ils récoltent, donc leur geste.
var _goods: int
## Quart de tour du champ, et son milieu sur la carte.
var _turn: float
var _center: Vector2
var _ground: Callable


## `start` : la part du champ déjà parcourue. À placer au milieu du champ.
func setup(layout: int, goods: int, start: float, center: Vector2, turn: float, ground: Callable) -> void:
	_harvest = CropHarvest.create(layout, start)
	_goods = goods
	_center = center
	_turn = turn
	_ground = ground


## `hands` : combien ils sont, au plus quatre. `path` les ramène chez eux, ou null.
func show_crew(faction: int, hands: int, is_rest: bool, path: FarmPath) -> void:
	var is_new: bool = faction != _faction
	if is_new:
		if _workers != null:
			_workers.queue_free()
		_faction = faction
		_workers = WORKERS_SCENE.instantiate()
		_workers.has_lantern = false
		add_child(_workers)
		_workers.top_level = true
		_workers.set_faction(faction)
		_workers.position = _stand()
	_workers.show_hands(hands)
	if is_new or not (is_rest or _workers.is_away()):
		_send_to_work()
	if is_new and is_rest:
		_workers.settle()
	if is_rest:
		if not _workers.is_homeward():
			_workers.go_home(_way_home(path), is_new)
	else:
		_workers.come_back()
	set_process(not is_rest and not _workers.is_away())


## Part du champ parcourue pendant ce tour.
func reaped() -> float:
	return _harvest.reaped


func workers() -> LabourersNode:
	return _workers


func _process(delta: float) -> void:
	_harvest.advance(delta)
	_send_to_work()


func _send_to_work() -> void:
	_workers.show_work(_stand(), _harvest.heading().rotated(_turn), _goods)


func _stand() -> Vector3:
	return _on_ground(_center + _harvest.stand.rotated(_turn))


func _way_home(path: FarmPath) -> Array[Vector3]:
	var way: Array[Vector3] = []
	if path != null:
		for point: Vector2 in path.from(MapSpace.to_map(_workers.position)):
			way.append(_on_ground(point))
	return way


func _on_ground(place: Vector2) -> Vector3:
	return MapSpace.to_scene(place) + Vector3.UP * maxf(_ground.call(place) as float, 0.0)
