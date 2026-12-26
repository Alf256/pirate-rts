class_name WhaleTrailSystem
extends GameSystem
## Chaque baleine laisse une file de ronds lisses et une marque d'écume à chaque souffle,
## au rythme de sa race. Une marque n'apparaît qu'une fois la baleine passée plus loin :
## elle ne dit jamais où elle est. Une tempête efface celles qu'elle recouvre.


## Ce qu'une baleine laisse en ce moment.
class Swim:
	extends RefCounted
	var last_place: Vector2
	var until_blow: float
	## Marques pas encore visibles, et leur attente en secondes.
	var hidden: Array[WhaleTrail] = []
	var waits: Array[float] = []


var _swims: Dictionary[int, Swim] = {}


func tick(state: Match, delta: float) -> void:
	_fade(state, delta)
	for whale_id: int in _swims.keys():
		# Prise ou enfuie : ses dernières marques diraient où elle était.
		if not state.whales.has(whale_id):
			_swims.erase(whale_id)
	for whale: Whale in state.whales.values():
		if not _swims.has(whale.id):
			var swim := Swim.new()
			swim.last_place = whale.position
			swim.until_blow = state.balance.whale_blow_interval[whale.breed]
			_swims[whale.id] = swim
		_reveal(state, _swims[whale.id], delta)
		_follow(state, whale, _swims[whale.id], delta)


func _fade(state: Match, delta: float) -> void:
	var storms: Array[Storm] = state.storms.values()
	var kept: Array[WhaleTrail] = []
	for trail: WhaleTrail in state.whale_trails:
		trail.freshness -= delta / state.balance.whale_trail_duration
		if trail.freshness > 0.0 and not WakeSystem.is_stormy(storms, trail.position):
			kept.append(trail)
	state.whale_trails = kept


func _reveal(state: Match, swim: Swim, delta: float) -> void:
	for index: int in swim.waits.size():
		swim.waits[index] -= delta
	while not swim.waits.is_empty() and swim.waits[0] <= 0.0:
		swim.waits.remove_at(0)
		var trail: WhaleTrail = swim.hidden.pop_front()
		if not WakeSystem.is_stormy(state.storms.values(), trail.position):
			state.whale_trails.append(trail)


func _follow(state: Match, whale: Whale, swim: Swim, delta: float) -> void:
	var length: float = state.balance.whale_trail_spacing[whale.breed]
	# Chassée, elle ne laisse rien : sa trace trahirait un baleinier caché. Un cachalot
	# plonge trop profond pour marquer la surface.
	if whale.hunter_id != 0 or (whale.is_under and whale.breed == WhaleBreed.SPERM):
		swim.last_place = whale.position
		return
	var swum: float = swim.last_place.distance_to(whale.position)
	if swum >= length:
		swim.last_place = whale.position
		# Au-delà, elle n'a pas nagé : elle reparaît ailleurs.
		if swum <= length * 2.0:
			_leave(state, whale, swim, false)
	if whale.is_under:
		return
	swim.until_blow -= delta
	if swim.until_blow <= 0.0:
		swim.until_blow = state.balance.whale_blow_interval[whale.breed]
		_leave(state, whale, swim, true)


func _leave(state: Match, whale: Whale, swim: Swim, is_blow: bool) -> void:
	var trail := WhaleTrail.new()
	trail.position = whale.position
	trail.heading = whale.heading
	trail.breed = whale.breed
	trail.is_blow = is_blow
	swim.hidden.append(trail)
	swim.waits.append(state.balance.whale_trail_delay)
