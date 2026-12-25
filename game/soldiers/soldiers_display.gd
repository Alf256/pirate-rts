class_name SoldiersDisplay
extends Node3D
## Affiche les soldats à terre de la vue reçue. À bord, c'est le navire qui les annonce.

const SOLDIERS_SCENE: PackedScene = preload("res://game/soldiers/soldiers_node.tscn")
const LABEL_SCENE: PackedScene = preload("res://game/soldiers/soldiers_label.tscn")

## Hauteur des personnages, sous leur étiquette.
const HEIGHT: float = 2.0

var _nodes: Dictionary[int, SoldiersNode] = {}
var _labels: Dictionary[int, Label3D] = {}
var _ground: Callable


## `ground` donne la hauteur du sol en un point de la carte.
func setup(ground: Callable) -> void:
	_ground = ground


func show_view(view: PlayerView) -> void:
	for soldiers_id: int in _nodes.keys():
		if not view.soldiers.has(soldiers_id) or view.soldiers[soldiers_id].is_aboard():
			_nodes[soldiers_id].queue_free()
			_nodes.erase(soldiers_id)
			_labels.erase(soldiers_id)
	for soldiers: Soldiers in view.soldiers.values():
		if soldiers.is_aboard():
			continue
		var height: float = maxf(_ground.call(soldiers.position) as float, 0.0)
		var place: Vector3 = MapSpace.to_scene(soldiers.position) + Vector3.UP * height
		var faction: int = view.players[soldiers.owner_id].faction
		if not _nodes.has(soldiers.id):
			_add(soldiers, place, faction)
		_nodes[soldiers.id].show_place(place)
		_nodes[soldiers.id].show_count(soldiers.count)
		_labels[soldiers.id].text = Soldiers.describe(soldiers.count, faction)


## Null s'ils sont à bord ou hors de vue.
func node_for(soldiers_id: int) -> SoldiersNode:
	return _nodes.get(soldiers_id)


func _add(soldiers: Soldiers, place: Vector3, faction: int) -> void:
	var node: SoldiersNode = SOLDIERS_SCENE.instantiate()
	add_child(node)
	node.position = place
	node.set_faction(faction)
	node.show_count(soldiers.count, true)
	var label: Label3D = LABEL_SCENE.instantiate()
	node.add_child(label)
	SignScale.follow(node, [label], HEIGHT)
	_nodes[soldiers.id] = node
	_labels[soldiers.id] = label
