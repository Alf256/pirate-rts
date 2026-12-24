class_name StormDisplay
extends Node3D
## Tempêtes, dessinées par-dessus le voile du brouillard de guerre : tous les
## joueurs les voient. Le dessin ne dépend que de la tempête, jamais d'un navire.

const STORM_SCENE: PackedScene = preload("res://game/storms/storm_node.tscn")

var _nodes: Dictionary[int, StormNode] = {}


func show_view(view: PlayerView) -> void:
	for storm_id: int in _nodes.keys():
		if not view.storms.has(storm_id):
			_nodes[storm_id].fade_out()
			_nodes.erase(storm_id)
	for storm: Storm in view.storms.values():
		if not _nodes.has(storm.id):
			var node: StormNode = STORM_SCENE.instantiate()
			add_child(node)
			_nodes[storm.id] = node
			node.start(storm)
		_nodes[storm.id].show_storm(storm)


func node_for(storm_id: int) -> StormNode:
	return _nodes.get(storm_id)
