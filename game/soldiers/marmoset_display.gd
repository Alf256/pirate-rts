class_name MarmosetDisplay
extends Node3D
## Les ouistitis partis voler : ils courent, fouillent, et reviennent avec un sac s'ils ont pris
## quelque chose.

var _nodes: Dictionary[int, MarmosetNode] = {}
var _ground: Callable


## `ground` donne la hauteur du sol en un point de la carte.
func setup(ground: Callable) -> void:
	_ground = ground


func show_view(view: PlayerView) -> void:
	for marmoset_id: int in _nodes.keys():
		if not view.marmosets.has(marmoset_id):
			_nodes[marmoset_id].queue_free()
			_nodes.erase(marmoset_id)
	for marmoset: Marmoset in view.marmosets.values():
		var place: Vector3 = MapSpace.to_scene(marmoset.position) + Vector3.UP * maxf(
			_ground.call(marmoset.position) as float, 0.0
		)
		if not _nodes.has(marmoset.id):
			var node := MarmosetNode.create()
			node.position = place
			add_child(node)
			_nodes[marmoset.id] = node
		_nodes[marmoset.id].show_marmoset(marmoset, place)


func node_for(marmoset_id: int) -> MarmosetNode:
	return _nodes.get(marmoset_id)
