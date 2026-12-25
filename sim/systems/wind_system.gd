class_name WindSystem
extends GameSystem
## Fait tourner le vent à intervalles réguliers. Il ne dépend d'aucun navire, donc il ne
## trahit rien.


## Part de vitesse d'un navire qui avance dans cette direction. Jamais nulle : un navire
## remonte toujours le vent.
static func speed_factor(state: Match, forward: Vector2) -> float:
	if not state.map.has_weather:
		return 1.0
	return 1.0 + state.balance.wind_effect * state.wind.way().dot(forward)


func setup(state: Match, _config: MatchConfig) -> void:
	state.wind.heading = randf() * TAU
	state.wind.time_left = state.balance.wind_change_time


func tick(state: Match, delta: float) -> void:
	var wind: Wind = state.wind
	wind.time_left -= delta
	if wind.time_left <= 0.0:
		wind.time_left += state.balance.wind_change_time
		wind.turn_left = randf_range(state.balance.wind_turn_min, state.balance.wind_turn_max)
		wind.turn_left *= [-1.0, 1.0].pick_random()
		wind.turn_rate = absf(wind.turn_left) / state.balance.wind_turn_time
	var turned: float = move_toward(wind.turn_left, 0.0, wind.turn_rate * delta)
	wind.heading = wrapf(wind.heading + wind.turn_left - turned, 0.0, TAU)
	wind.turn_left = turned
