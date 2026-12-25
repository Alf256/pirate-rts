class_name StormSystem
extends GameSystem
## Fait alterner calme et gros temps : une ou plusieurs tempêtes se forment, vivent,
## se dissipent, puis la mer reste calme un moment. Elles naissent en mer, jamais
## sur un port. Leur place ne dépend d'aucun navire, donc elle ne trahit rien.

const MAX_TRIES: int = 200
## Rythme des changements de cap, par seconde.
const BENDING: float = 0.07

var _last_id: int = 0
## Tempêtes encore à venir dans ce gros temps, et attente avant la prochaine.
var _to_form: int = 0
var _wait: float = 0.0


## Deux tempêtes superposées ne ralentissent pas davantage : la plus forte compte.
static func speed_factor(state: Match, point: Vector2) -> float:
	var strength: float = 0.0
	for storm: Storm in state.storms.values():
		if storm.strength > strength and storm.covers(point):
			strength = storm.strength
	return lerpf(1.0, state.balance.storm_speed_factor, strength)


func tick(state: Match, delta: float) -> void:
	for storm: Storm in state.storms.values():
		_live(state, storm, delta)
	if not state.map.has_weather or state.balance.storm_count == 0:
		return
	if _to_form == 0 and state.storms.is_empty():
		_to_form = randi_range(1, state.balance.storm_count)
		_wait = randf_range(state.balance.storm_calm_min, state.balance.storm_calm_max)
	_wait -= delta
	if _to_form > 0 and _wait <= 0.0 and _form(state):
		_to_form -= 1
		_wait = randf_range(0.0, state.balance.storm_gap_max)


func _live(state: Match, storm: Storm, delta: float) -> void:
	var balance: Balance = state.balance
	storm.velocity = storm.velocity.rotated(
		balance.storm_turn * sin(storm.phase + storm.age * BENDING) * delta
	)
	storm.position += storm.velocity * delta
	storm.age += delta
	storm.time_left -= delta
	# Au bord de la carte, elle se dissipe au lieu de disparaître d'un coup.
	if not state.map.bounds.has_point(storm.position):
		storm.time_left = minf(storm.time_left, balance.storm_duration * balance.storm_fading_share)
	if storm.time_left <= 0.0:
		state.storms.erase(storm.id)
	else:
		storm.evolve(balance)


## Faux si aucune place n'a été trouvée : nouvel essai au pas suivant.
func _form(state: Match) -> bool:
	var balance: Balance = state.balance
	for _try: int in MAX_TRIES:
		var place: Vector2 = _random_point(state.map.bounds)
		if not _is_free(state, place):
			continue
		var storm := Storm.new()
		_last_id += 1
		storm.id = _last_id
		storm.position = place
		# Vers un point de la carte, pour ne pas en sortir aussitôt.
		storm.velocity = place.direction_to(_random_point(state.map.bounds)) * balance.storm_speed
		storm.time_left = balance.storm_duration
		storm.phase = randf() * TAU
		storm.evolve(balance)
		state.storms[storm.id] = storm
		return true
	return false


func _is_free(state: Match, place: Vector2) -> bool:
	if state.map.is_land(place):
		return false
	for port: Port in state.ports.values():
		if port.position.distance_to(place) <= state.balance.storm_radius:
			return false
	return state.storms.values().all(func(other: Storm) -> bool:
		return other.position.distance_to(place) > state.balance.storm_radius * 2.0
	)


func _random_point(area: Rect2) -> Vector2:
	return area.position + area.size * Vector2(randf(), randf())
