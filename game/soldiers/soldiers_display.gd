class_name SoldiersDisplay
extends Node3D
## Affiche les soldats à terre de la vue reçue. À bord, c'est le navire qui les annonce.
## En attendant leurs propres modèles (#140), ils ont ceux des colons.

const FIGURES_SCENE: PackedScene = preload("res://game/settlers/settlers_node.tscn")
const LABEL_SCENE: PackedScene = preload("res://game/soldiers/soldiers_label.tscn")

## Hauteur des personnages, sous leur étiquette.
const HEIGHT: float = 2.0

var _nodes: Dictionary[int, SettlersNode] = {}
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
			_add(soldiers.id, place, faction, view.balance().soldiers_per_unit)
		_nodes[soldiers.id].show_state(place, Goods.NONE, false)
		_nodes[soldiers.id].show_count(soldiers.count)
		_labels[soldiers.id].text = Soldiers.describe(soldiers.count, faction)


## Null s'ils sont à bord ou hors de vue.
func node_for(soldiers_id: int) -> SettlersNode:
	return _nodes.get(soldiers_id)


func _add(soldiers_id: int, place: Vector3, faction: int, size: int) -> void:
	var node: SettlersNode = FIGURES_SCENE.instantiate()
	add_child(node)
	node.position = place
	node.set_faction(faction, size)
	var label: Label3D = LABEL_SCENE.instantiate()
	node.add_child(label)
	SignScale.follow(node, [label], HEIGHT)
	_nodes[soldiers_id] = node
	_labels[soldiers_id] = label
