class_name DerelictDisplay
extends Node3D
## Épaves à explorer dont le joueur se souvient. Chacune dit comment la vider, puis où en est
## l'exploration.

const MODEL: PackedScene = preload("res://assets/models/derelict.glb")
const LABEL_HEIGHT: float = 9.0

var _nodes: Dictionary[int, Node3D] = {}
var _labels: Dictionary[int, Label3D] = {}


func show_view(view: PlayerView) -> void:
	for id: int in _nodes.keys():
		if not view.derelicts.has(id):
			_nodes[id].queue_free()
			_nodes.erase(id)
			_labels.erase(id)
	for derelict: Derelict in view.derelicts.values():
		if not _nodes.has(derelict.id):
			_add(derelict)
		_labels[derelict.id].text = describe(derelict)


static func describe(derelict: Derelict) -> String:
	if derelict.progress > 0.0:
		return "Exploration  ·  %d %%" % roundi(derelict.progress * 100.0)
	return "Épave à explorer"


func node_for(id: int) -> Node3D:
	return _nodes.get(id)


func _add(derelict: Derelict) -> void:
	var node: Node3D = FactionModels.create(MODEL)
	node.position = MapSpace.to_scene(derelict.position)
	node.rotation.y = MapSpace.to_yaw(derelict.heading)
	add_child(node)
	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.pixel_size = 0.06
	label.font_size = 32
	label.outline_size = 10
	label.modulate = WreckDisplay.LABEL_COLOR
	label.position.y = LABEL_HEIGHT
	node.add_child(label)
	SignScale.follow(node, [label])
	_nodes[derelict.id] = node
	_labels[derelict.id] = label
