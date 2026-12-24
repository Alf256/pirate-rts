class_name SettlersDisplay
extends Node3D
## Affiche les colons de la vue reçue.

const SETTLERS_SCENE: PackedScene = preload("res://game/settlers/settlers_node.tscn")

var _nodes: Dictionary[int, SettlersNode] = {}
var _ground: Callable


## `ground` donne la hauteur du sol en un point de la carte.
func setup(ground: Callable) -> void:
	_ground = ground


func show_view(view: PlayerView) -> void:
	for settlers_id: int in _nodes.keys():
		if not view.settlers.has(settlers_id):
			_nodes[settlers_id].queue_free()
			_nodes.erase(settlers_id)
	for settlers: Settlers in view.settlers.values():
		var height: float = maxf(_ground.call(settlers.position) as float, 0.0)
		var place: Vector3 = MapSpace.to_scene(settlers.position) + Vector3.UP * height
		if not _nodes.has(settlers.id):
			var node: SettlersNode = SETTLERS_SCENE.instantiate()
			add_child(node)
			node.position = place
			node.set_faction(view.players[settlers.owner_id].faction)
			_nodes[settlers.id] = node
		var is_home: bool = settlers.position == view.ports[settlers.port_id].position
		_nodes[settlers.id].show_state(place, settlers.carried, is_home)


func node_for(settlers_id: int) -> SettlersNode:
	return _nodes.get(settlers_id)
