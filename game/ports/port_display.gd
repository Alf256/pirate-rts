class_name PortDisplay
extends Node3D
## Affiche les ports de la vue reçue.

const PORT_SCENE: PackedScene = preload("res://game/ports/port_node.tscn")

var _nodes: Dictionary[int, PortNode] = {}


func show_view(view: PlayerView) -> void:
	for port: Port in view.ports.values():
		var faction: int = view.players[port.owner_id].faction
		if not _nodes.has(port.id):
			var node: PortNode = PORT_SCENE.instantiate()
			node.position = MapSpace.to_scene(port.position)
			add_child(node)
			node.set_faction(faction)
			_nodes[port.id] = node
		if port.owner_id == view.player_id and Faction.is_merchant(faction):
			_nodes[port.id].show_stockpile(port)


func node_for(port_id: int) -> PortNode:
	return _nodes.get(port_id)
