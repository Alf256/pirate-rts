class_name FleetDisplay
extends Node3D
## Affiche les navires de la vue reçue, ni plus ni moins.

const SHIP_SCENE: PackedScene = preload("res://game/ships/ship_node.tscn")

var _nodes: Dictionary[int, ShipNode] = {}
var _owners: Dictionary[int, int] = {}


func show_view(view: PlayerView) -> void:
	for ship_id: int in _nodes.keys():
		if not view.ships.has(ship_id):
			_nodes[ship_id].queue_free()
			_nodes.erase(ship_id)
			_owners.erase(ship_id)
	for ship: Ship in view.ships.values():
		if _nodes.has(ship.id):
			_nodes[ship.id].follow(ship)
		else:
			var node: ShipNode = SHIP_SCENE.instantiate()
			add_child(node)
			node.place(ship)
			_nodes[ship.id] = node
		if _owners.get(ship.id) != ship.owner_id:
			_owners[ship.id] = ship.owner_id
			_nodes[ship.id].set_faction(view.players[ship.owner_id].faction)


func node_for(ship_id: int) -> ShipNode:
	return _nodes.get(ship_id)
