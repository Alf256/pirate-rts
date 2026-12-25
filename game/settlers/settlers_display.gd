class_name SettlersDisplay
extends Node3D
## Affiche les colons de la vue reçue.

## Une unité s'est ouvert un passage jusqu'ici.
signal ground_taken(center: Vector2, radius: float)

const SETTLERS_SCENE: PackedScene = preload("res://game/settlers/settlers_node.tscn")

## Largeur du sentier, et distance entre deux passages coupés.
const TRAIL_RADIUS: float = 2.4
const TRAIL_STEP: float = 1.6

var _nodes: Dictionary[int, SettlersNode] = {}
## Dernier point du sentier de chaque unité.
var _trails: Dictionary[int, Vector2] = {}
var _ground: Callable
var _work_spot: Callable


## `ground` donne la hauteur du sol en un point de la carte, `work_spot` le poste de
## travail d'un gisement.
func setup(ground: Callable, work_spot: Callable) -> void:
	_ground = ground
	_work_spot = work_spot


func show_view(view: PlayerView) -> void:
	for settlers_id: int in _nodes.keys():
		if not view.settlers.has(settlers_id):
			_nodes[settlers_id].queue_free()
			_nodes.erase(settlers_id)
			_trails.erase(settlers_id)
	for settlers: Settlers in view.settlers.values():
		var place: Vector3 = _place_at(settlers.position)
		if not _nodes.has(settlers.id):
			var node: SettlersNode = SETTLERS_SCENE.instantiate()
			add_child(node)
			node.position = place
			node.set_faction(view.players[settlers.owner_id].faction)
			node.show_count(settlers.count, true)
			_nodes[settlers.id] = node
			_trails[settlers.id] = settlers.position
		var is_home: bool = settlers.position == view.ports[settlers.port_id].position
		if settlers.is_working:
			_show_work(settlers)
		else:
			_nodes[settlers.id].show_state(place, settlers.carried, is_home)
		_nodes[settlers.id].show_count(settlers.count)
		_clear_trail(settlers)


## La vue ne les contient déjà plus : on montre la chute des derniers.
func show_event(event: MatchEvent) -> void:
	if event.type != LandCombatSystem.LOST or event.data["kind"] != LandCombatSystem.Kind.SETTLERS:
		return
	var node: SettlersNode = SETTLERS_SCENE.instantiate()
	add_child(node)
	node.position = _place_at(event.data["position"] as Vector2)
	node.set_faction(event.data["faction"] as int)
	node.show_state(node.position, Goods.NONE, false)
	node.show_count(event.data["count"] as int, true)
	node.show_count(0)
	get_tree().create_timer(SettlersNode.BURIAL_TIME + 0.5).timeout.connect(node.queue_free)


func _show_work(settlers: Settlers) -> void:
	var place: Vector2 = settlers.position
	var direction: Vector2 = settlers.work_place - place
	if settlers.work_goods != Goods.NONE:
		var spot: PackedVector2Array = _work_spot.call(settlers.work_place)
		if not spot.is_empty():
			place = spot[0]
			direction = spot[1]
	_nodes[settlers.id].show_work(_place_at(place), direction, settlers.work_goods)


func _place_at(point: Vector2) -> Vector3:
	return MapSpace.to_scene(point) + Vector3.UP * maxf(_ground.call(point) as float, 0.0)


## Coupe aussi ce qui se trouve entre deux vues reçues.
func _clear_trail(settlers: Settlers) -> void:
	while settlers.position.distance_to(_trails[settlers.id]) > TRAIL_STEP:
		_trails[settlers.id] = _trails[settlers.id].move_toward(settlers.position, TRAIL_STEP)
		ground_taken.emit(_trails[settlers.id], TRAIL_RADIUS)


func node_for(settlers_id: int) -> SettlersNode:
	return _nodes.get(settlers_id)
