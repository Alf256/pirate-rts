class_name StormSystem
extends GameSystem
## Garde un nombre fixe de tempêtes sur la carte. Chacune avance tout droit, puis
## se dissipe : une autre se forme ailleurs, jamais sur un port. Leur place ne
## dépend d'aucun navire, donc elle ne trahit rien.

const MAX_TRIES: int = 200

var _last_id: int = 0


## Deux tempêtes superposées ne ralentissent pas davantage.
static func speed_factor(state: Match, point: Vector2) -> float:
	for storm: Storm in state.storms.values():
		if storm.covers(point):
			return state.balance.storm_speed_factor
	return 1.0


func setup(state: Match, _config: MatchConfig) -> void:
	_fill(state, [])


func tick(state: Match, delta: float) -> void:
	var left: Array[Vector2] = []
	for storm: Storm in state.storms.values():
		storm.position += storm.velocity * delta
		storm.time_left -= delta
		if storm.time_left <= 0.0 or not state.map.bounds.has_point(storm.position):
			state.storms.erase(storm.id)
			left.append(storm.position)
	_fill(state, left)


## `avoided` : endroits où une tempête vient de disparaître.
func _fill(state: Match, avoided: Array[Vector2]) -> void:
	if not state.map.has_storms:
		return
	while state.storms.size() < state.balance.storm_count:
		if not _form(state, avoided):
			return


## Faux si aucune place n'a été trouvée : nouvel essai au pas suivant.
func _form(state: Match, avoided: Array[Vector2]) -> bool:
	var balance: Balance = state.balance
	for _try: int in MAX_TRIES:
		var place: Vector2 = _random_point(state.map.bounds)
		if not _is_free(state, place, avoided):
			continue
		var storm := Storm.new()
		_last_id += 1
		storm.id = _last_id
		storm.position = place
		storm.radius = balance.storm_radius
		# Vers un point de la carte, pour ne pas en sortir aussitôt.
		storm.velocity = place.direction_to(_random_point(state.map.bounds)) * balance.storm_speed
		storm.time_left = balance.storm_duration
		state.storms[storm.id] = storm
		return true
	return false


func _is_free(state: Match, place: Vector2, avoided: Array[Vector2]) -> bool:
	if state.map.is_land(place):
		return false
	for port: Port in state.ports.values():
		if port.position.distance_to(place) <= state.balance.storm_radius:
			return false
	var others: Array[Vector2] = avoided.duplicate()
	for storm: Storm in state.storms.values():
		others.append(storm.position)
	return others.all(func(other: Vector2) -> bool:
		return other.distance_to(place) > state.balance.storm_radius * 2.0
	)


func _random_point(area: Rect2) -> Vector2:
	return area.position + area.size * Vector2(randf(), randf())
