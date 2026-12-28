class_name WhaleDisplay
extends Node3D
## Baleines que le joueur voit. Leur race et leur niveau se lisent sous le pointeur : `SeaHover`.
## `WhaleboatDisplay` montre leur chasse.

## À partir de ce niveau, elle porte des cicatrices et de vieux harpons.
const OLD_LEVEL: int = 4
## Assez vieille pour heurter les navires : un cercle rouge à ne pas franchir.
const DANGER_COLOR: Color = Color(1.0, 0.38, 0.28)
const RING_HEIGHT: float = 0.4

var _nodes: Dictionary[int, WhaleNode] = {}
var _dangers: Dictionary[int, RangeRing] = {}
var _clock := ViewClock.new()


func _process(delta: float) -> void:
	_clock.advance(delta)
	for id: int in _nodes.keys():
		_nodes[id].advance(delta, _clock.now)
		if _dangers.has(id):
			_dangers[id].position = _nodes[id].position + Vector3.UP * RING_HEIGHT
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
	for id: int in _dangers.keys():
		if not view.whales.has(id) or view.whales[id].is_far:
			_dangers[id].queue_free()
			_dangers.erase(id)
	for whale: Whale in view.whales.values():
		if not whale.is_far:
			_show_danger(whale, balance)


func node_for(whale_id: int) -> WhaleNode:
	return _nodes.get(whale_id)


## Le cercle suit la baleine.
func _show_danger(whale: Whale, balance: Balance) -> void:
	var is_dangerous: bool = balance.whale_ram_damage.has(whale.level)
	if is_dangerous and not _dangers.has(whale.id):
		var ring := RangeRing.new()
		ring.show_range(balance.whale_ram_range, Color(DANGER_COLOR, 0.6), 0.35)
		ring.position = _nodes[whale.id].position + Vector3.UP * RING_HEIGHT
		add_child(ring)
		_dangers[whale.id] = ring
	if _dangers.has(whale.id):
		_dangers[whale.id].visible = is_dangerous and not whale.is_under
