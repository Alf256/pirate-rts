class_name WhaleDisplay
extends Node3D
## Baleines que le joueur voit, leur race et leur niveau, et filin de harpon qui relie une
## baleine à son chasseur.

const LINE_COLOR: Color = Color(0.16, 0.11, 0.07)
const LINE_RADIUS: float = 0.09
## Hauteurs du filin sur le navire et sur la baleine.
const DECK_HEIGHT: float = 3.0 * ModelScale.SHIP
const BACK_HEIGHT: float = 0.3
const LABEL_HEIGHT: float = 7.0
## À partir de ce niveau, elle porte des cicatrices et de vieux harpons.
const OLD_LEVEL: int = 4
const LABEL_COLOR: Color = Color(1.0, 0.86, 0.45)

var _nodes: Dictionary[int, WhaleNode] = {}
## Baleine harponnée : son chasseur.
var _hunters: Dictionary[int, int] = {}
var _lines: Dictionary[int, MeshInstance3D] = {}
var _labels: Dictionary[int, Label3D] = {}
var _fleet: FleetDisplay
var _clock := ViewClock.new()


func setup(fleet: FleetDisplay) -> void:
	_fleet = fleet


func _process(delta: float) -> void:
	_clock.advance(delta)
	for id: int in _nodes.keys():
		_nodes[id].advance(delta, _clock.now)
		if _labels.has(id):
			(_labels[id].get_parent() as Node3D).position = _nodes[id].position
		if _hunters.has(id):
			_stretch(id)
		elif _nodes[id].is_gone():
			_nodes[id].queue_free()
			_nodes.erase(id)


func show_view(view: PlayerView) -> void:
	_clock.receive(view.time)
	for id: int in _nodes:
		if not view.whales.has(id):
			_nodes[id].leave()
	for whale: Whale in view.whales.values():
		if not _nodes.has(whale.id):
			var node := WhaleNode.new()
			node.position = MapSpace.to_scene(whale.position)
			add_child(node)
			_nodes[whale.id] = node
		# De loin, on ne sait pas encore laquelle c'est.
		if not whale.is_far:
			if _nodes[whale.id].breed != whale.breed:
				_nodes[whale.id].wear(whale.breed)
			_nodes[whale.id].is_old = whale.level >= OLD_LEVEL
		_nodes[whale.id].show_whale(whale, view.time)
	for id: int in _hunters.keys():
		if not view.whales.has(id) or view.whales[id].hunter_id == 0:
			_drop_line(id)
	for id: int in _labels.keys():
		if not view.whales.has(id) or view.whales[id].is_far:
			_drop_label(id)
	for whale: Whale in view.whales.values():
		if not whale.is_far:
			if not _labels.has(whale.id):
				_add_label(whale.id)
			_labels[whale.id].text = "%s\nniveau %d" % [WhaleBreed.NAMES[whale.breed], whale.level]
		if whale.hunter_id != 0:
			if not _hunters.has(whale.id):
				_add_line(whale.id)
			_hunters[whale.id] = whale.hunter_id
			if not whale.is_far:
				_labels[whale.id].text += "\nHarponnée  ·  %d %%" % roundi(whale.progress * 100.0)


func node_for(whale_id: int) -> WhaleNode:
	return _nodes.get(whale_id)


func _add_line(id: int) -> void:
	var rope := CylinderMesh.new()
	rope.top_radius = LINE_RADIUS
	rope.bottom_radius = LINE_RADIUS
	rope.height = 1.0
	rope.radial_segments = 5
	rope.rings = 1
	var material := StandardMaterial3D.new()
	material.albedo_color = LINE_COLOR
	rope.material = material
	_lines[id] = MeshInstance3D.new()
	_lines[id].mesh = rope
	_lines[id].visible = false
	add_child(_lines[id])


func _add_label(id: int) -> void:
	var holder := Node3D.new()
	add_child(holder)
	holder.position = _nodes[id].position
	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.pixel_size = 0.06
	label.font_size = 40
	label.outline_size = 12
	label.modulate = LABEL_COLOR
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	label.position.y = LABEL_HEIGHT
	holder.add_child(label)
	SignScale.follow(holder, [label])
	_labels[id] = label


func _drop_line(id: int) -> void:
	_lines[id].queue_free()
	_lines.erase(id)
	_hunters.erase(id)


func _drop_label(id: int) -> void:
	_labels[id].get_parent().queue_free()
	_labels.erase(id)


func _stretch(id: int) -> void:
	var whale: Vector3 = _nodes[id].position + Vector3.UP * BACK_HEIGHT
	var ship: ShipNode = _fleet.node_for(_hunters[id]) if _fleet != null else null
	_lines[id].visible = ship != null
	if ship == null:
		return
	var deck: Vector3 = ship.position + Vector3.UP * DECK_HEIGHT
	var along: Vector3 = whale - deck
	var side: Vector3 = along.cross(Vector3.UP).normalized()
	_lines[id].transform = Transform3D(
		Basis(side, along, side.cross(along).normalized()), (deck + whale) / 2.0
	)
