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
		if port.owner_id == view.player_id:
			_nodes[port.id].show_construction(port)


## 0 : aucun port sélectionné.
func show_selected(selected_id: int) -> void:
	for port_id: int in _nodes:
		_nodes[port_id].show_selected(port_id == selected_id)


func node_for(port_id: int) -> PortNode:
	return _nodes.get(port_id)
