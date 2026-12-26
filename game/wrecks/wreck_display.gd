class_name WreckDisplay
extends Node3D
## Épaves des navires amiraux que le joueur connaît. La sienne dit comment reprendre ses
## améliorations.

const LABEL_HEIGHT: float = 9.0
const LABEL_COLOR: Color = Color(1.0, 0.86, 0.45)

var _nodes: Dictionary[int, WreckModel] = {}
var _places: Dictionary[int, Vector2] = {}
var _label: Label3D


func show_view(view: PlayerView) -> void:
	for owner_id: int in _nodes.keys():
		# Une nouvelle épave remplace l'ancienne.
		if not view.wrecks.has(owner_id) or view.wrecks[owner_id].position != _places[owner_id]:
			_nodes[owner_id].queue_free()
			_nodes.erase(owner_id)
			_places.erase(owner_id)
			if owner_id == view.player_id:
				_label = null
	for wreck: Wreck in view.wrecks.values():
		if not _nodes.has(wreck.owner_id):
			_add(wreck, view)
		if wreck.owner_id == view.player_id:
			_label.text = _describe(wreck)


func node_for(owner_id: int) -> WreckModel:
	return _nodes.get(owner_id)


func _add(wreck: Wreck, view: PlayerView) -> void:
	var node := WreckModel.create(wreck.type, view.players[wreck.owner_id].faction)
	node.position = MapSpace.to_scene(wreck.position)
	node.rotation.y = MapSpace.to_yaw(wreck.heading)
	node.scale = Vector3.ONE * ModelScale.SHIP
	add_child(node)
	_nodes[wreck.owner_id] = node
	_places[wreck.owner_id] = wreck.position
	if wreck.owner_id == view.player_id:
		_label = Label3D.new()
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_label.no_depth_test = true
		_label.pixel_size = 0.06
		_label.font_size = 40
		_label.outline_size = 12
		_label.modulate = LABEL_COLOR
		_label.position.y = LABEL_HEIGHT
		node.add_child(_label)
		SignScale.follow(node, [_label])


static func _describe(wreck: Wreck) -> String:
	if wreck.search_progress > 0.0:
		return "Améliorations  ·  %d %%" % roundi(wreck.search_progress * 100.0)
	return "Votre épave : %d amélioration%s" % [
		wreck.modules.size(), "s" if wreck.modules.size() > 1 else ""
	]
