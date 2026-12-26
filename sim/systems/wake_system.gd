class_name WakeSystem
extends GameSystem
## Chaque navire en route laisse une trace sur l'eau. Chargé, il s'enfonce : sa trace
## est plus large et tient plus longtemps. Une tempête efface ce qu'elle recouvre.

## Là où chaque navire a laissé son dernier morceau de trace.
var _last_places: Dictionary[int, Vector2] = {}


func tick(state: Match, delta: float) -> void:
	_fade(state, delta)
	for ship_id: int in _last_places.keys():
		if not state.ships.has(ship_id):
			_last_places.erase(ship_id)
	for ship: Ship in state.ships.values():
		_follow(state, ship)


func _fade(state: Match, delta: float) -> void:
	var balance: Balance = state.balance
	var storms: Array[Storm] = state.storms.values()
	var kept: Array[WakeTrail] = []
	for trail: WakeTrail in state.wake_trails:
		trail.freshness -= delta / balance.wake_duration(trail.is_wide)
		if trail.freshness > 0.0 and not is_stormy(storms, trail.position):
			kept.append(trail)
	state.wake_trails = kept


func _follow(state: Match, ship: Ship) -> void:
	var length: float = state.balance.wake_piece_length
	var last: Vector2 = _last_places.get_or_add(ship.id, ship.position)
	var sailed: float = last.distance_to(ship.position)
	if sailed < length:
		return
	_last_places[ship.id] = ship.position
	# Il n'a pas parcouru cette distance : il revient d'Europe, par exemple.
	if sailed > length * 2.0:
		return
	var trail := WakeTrail.new()
	trail.position = last.lerp(ship.position, 0.5)
	trail.heading = last.angle_to_point(ship.position)
	trail.is_wide = ship.has_cargo
	if not is_stormy(state.storms.values(), trail.position):
		state.wake_trails.append(trail)


static func is_stormy(storms: Array[Storm], place: Vector2) -> bool:
	for storm: Storm in storms:
		if storm.covers(place):
			return true
	return false
