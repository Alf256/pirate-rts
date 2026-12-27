class_name StormDisplay
extends Node3D
## Tempêtes que le joueur voit, dessinées sous le voile du brouillard de guerre : il cache
## ce qui en dépasse la vue. Les nuages ne s'écartent que devant les navires déjà visibles
## pour ce joueur : ils ne trahissent jamais un navire caché.

const STORM_SCENE: PackedScene = preload("res://game/storms/storm_node.tscn")

var _nodes: Dictionary[int, StormNode] = {}


func show_view(view: PlayerView) -> void:
	for storm_id: int in _nodes.keys():
		if not view.storms.has(storm_id):
			_nodes[storm_id].fade_out()
			_nodes.erase(storm_id)
	var ships: Dictionary[int, Vector2] = {}
	for ship: Ship in view.ships.values():
		ships[ship.id] = ship.position
	for storm: Storm in view.storms.values():
		if not _nodes.has(storm.id):
			var node: StormNode = STORM_SCENE.instantiate()
			add_child(node)
			_nodes[storm.id] = node
			node.start(storm)
		_nodes[storm.id].show_storm(storm)
		_nodes[storm.id].show_ships(ships)


## Le vent s'arrête avec la partie.
func _exit_tree() -> void:
	StormWind.blow([])


func _process(_delta: float) -> void:
	StormWind.blow(gales())


## Vent de chaque tempête, là où elle est dessinée. Une tempête qui s'efface ne souffle plus.
func gales() -> Array[StormWind.Gale]:
	var found: Array[StormWind.Gale] = []
	for node: StormNode in _nodes.values():
		found.append(node.gale())
	return found


func node_for(storm_id: int) -> StormNode:
	return _nodes.get(storm_id)
