class_name SettlersDisplay
extends Node3D
## Affiche les colons de la vue reçue.

## Une unité s'est ouvert un passage jusqu'ici.
signal ground_taken(center: Vector2, radius: float)

const SETTLERS_SCENE: PackedScene = preload("res://game/settlers/settlers_node.tscn")

## Largeur du sentier, et distance entre deux passages coupés.
const TRAIL_RADIUS: float = 1.5
const TRAIL_STEP: float = 1.0

var _nodes: Dictionary[int, SettlersNode] = {}
## Dernier point du sentier de chaque unité.
var _trails: Dictionary[int, Vector2] = {}
var _ground: Callable
var _worksite: Callable


## `ground` donne la hauteur du sol en un point de la carte, et `worksite` la place
## où des colons occupés travaillent.
func setup(ground: Callable, worksite: Callable) -> void:
	_ground = ground
	_worksite = worksite


func show_view(view: PlayerView) -> void:
	for settlers_id: int in _nodes.keys():
		if not view.settlers.has(settlers_id):
			_nodes[settlers_id].queue_free()
			_nodes.erase(settlers_id)
			_trails.erase(settlers_id)
	for settlers: Settlers in view.settlers.values():
		var height: float = maxf(_ground.call(settlers.position) as float, 0.0)
		var place: Vector3 = MapSpace.to_scene(settlers.position) + Vector3.UP * height
		if not _nodes.has(settlers.id):
			var node: SettlersNode = SETTLERS_SCENE.instantiate()
			add_child(node)
			node.position = place
			node.set_faction(view.players[settlers.owner_id].faction)
			_nodes[settlers.id] = node
			_trails[settlers.id] = settlers.position
		var is_home: bool = settlers.position == view.ports[settlers.port_id].position
		if is_home and settlers.is_busy():
			_nodes[settlers.id].show_work(_worksite.call(settlers) as Transform3D)
		else:
			_nodes[settlers.id].show_state(place, settlers.carried, is_home)
		_clear_trail(settlers)


## Coupe aussi ce qui se trouve entre deux vues reçues.
func _clear_trail(settlers: Settlers) -> void:
	while settlers.position.distance_to(_trails[settlers.id]) > TRAIL_STEP:
		_trails[settlers.id] = _trails[settlers.id].move_toward(settlers.position, TRAIL_STEP)
		ground_taken.emit(_trails[settlers.id], TRAIL_RADIUS)


func node_for(settlers_id: int) -> SettlersNode:
	return _nodes.get(settlers_id)
