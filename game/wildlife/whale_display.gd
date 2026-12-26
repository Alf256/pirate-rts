class_name WhaleDisplay
extends Node3D
## Baleines que le joueur voit, leur race et leur niveau. `WhaleboatDisplay` montre leur
## chasse.

const LABEL_HEIGHT: float = 7.0
## À partir de ce niveau, elle porte des cicatrices et de vieux harpons.
const OLD_LEVEL: int = 4
const LABEL_COLOR: Color = Color(1.0, 0.86, 0.45)
## Assez vieille pour heurter les navires : un nom rouge, et un cercle à ne pas franchir.
const DANGER_COLOR: Color = Color(1.0, 0.38, 0.28)
const RING_HEIGHT: float = 0.4

var _nodes: Dictionary[int, WhaleNode] = {}
var _labels: Dictionary[int, Label3D] = {}
var _dangers: Dictionary[int, RangeRing] = {}
var _clock := ViewClock.new()


func _process(delta: float) -> void:
	_clock.advance(delta)
	for id: int in _nodes.keys():
		_nodes[id].advance(delta, _clock.now)
		if _labels.has(id):
			(_labels[id].get_parent() as Node3D).position = _nodes[id].position
		if _nodes[id].is_gone():
			_nodes[id].queue_free()
			_nodes.erase(id)


func show_view(view: PlayerView) -> void:
	_clock.receive(view.time)
	var balance: Balance = view.balance()
	for id: int in _nodes:
		if view.whales.has(id):
			continue
		var hunter: Ship = view.ships.get(_nodes[id].hunter_id)
		if hunter != null and hunter.flensing != null:
			# Prise : elle est maintenant le long du navire.
			_nodes[id].vanish()
		else:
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
	for id: int in _labels.keys():
		if not view.whales.has(id) or view.whales[id].is_far:
			_drop_label(id)
	for whale: Whale in view.whales.values():
		if not whale.is_far:
			if not _labels.has(whale.id):
				_add_label(whale.id)
			_labels[whale.id].text = "%s\nniveau %d" % [WhaleBreed.NAMES[whale.breed], whale.level]
			_show_danger(whale, balance)


func node_for(whale_id: int) -> WhaleNode:
	return _nodes.get(whale_id)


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


## Le cercle suit la baleine avec son nom.
func _show_danger(whale: Whale, balance: Balance) -> void:
	var is_dangerous: bool = balance.whale_ram_damage.has(whale.level)
	_labels[whale.id].modulate = DANGER_COLOR if is_dangerous else LABEL_COLOR
	if is_dangerous:
		_labels[whale.id].text += "  ·  dangereuse"
	if is_dangerous and not _dangers.has(whale.id):
		var ring := RangeRing.new()
		ring.show_range(balance.whale_ram_range, Color(DANGER_COLOR, 0.6), 0.35)
		ring.position.y = RING_HEIGHT
		_labels[whale.id].get_parent().add_child(ring)
		_dangers[whale.id] = ring
	if _dangers.has(whale.id):
		_dangers[whale.id].visible = is_dangerous and not whale.is_under


func _drop_label(id: int) -> void:
	_dangers.erase(id)
	_labels[id].get_parent().queue_free()
	_labels.erase(id)
