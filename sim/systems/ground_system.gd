class_name CraterSystem
extends GameSystem
## Un boulet qui tombe à terre creuse un cratère et brise les arbres proches. Un second au même
## endroit l'agrandit. Un joueur ne connaît un cratère, et les arbres brisés, qu'une fois la
## place en vue. Il se rebouche avec le temps, ou quand on bâtit dessus.

## `is_fresh` : le boulet vient de tomber. Sinon le joueur découvre un vieux trou.
const MADE: StringName = &"crater_made"
const FILLED: StringName = &"crater_filled"

## Cratères regardés à chaque pas : tous le sont en une ou deux secondes, sans à-coup.
const LOOKED_AT: int = 8

var _next: int = 0


## `scatter` : le boulet tombe jusqu'à cette distance de `place`.
static func strike(state: Match, place: Vector2, scatter: float = 0.0) -> void:
	var balance: Balance = state.balance
	place += Vector2.from_angle(state.dice.randf() * TAU) * state.dice.randf() * scatter
	if not _can_dig(state, place):
		return
	var crater: Crater = _crater_at(state, place)
	if crater == null:
		if state.craters.size() >= balance.crater_limit:
			_fill_oldest(state)
		crater = Crater.new()
		crater.id = state.new_id()
		crater.position = place
		crater.radius = balance.crater_radius
		state.craters[crater.id] = crater
	else:
		crater.radius = minf(crater.radius + balance.crater_growth, balance.crater_max_radius)
	crater.time = state.time
	for tree: int in state.map.forest().near(place, balance.crater_tree_reach):
		if not state.felled.has(tree):
			state.felled[tree] = true
			state.shelled[tree] = true
			crater.trees.append(tree)
	_tell(state, crater, FogOfWar.witnesses(state, [crater.position], []), true)


## Redit à un joueur qui revient les cratères qu'il connaissait.
static func tell_known(state: Match, player_id: int) -> void:
	for crater: Crater in state.craters.values():
		if crater.known.has(player_id):
			_send(state, crater, crater.known[player_id], [player_id], false)


func tick(state: Match, _delta: float) -> void:
	var ids: Array[int] = state.craters.keys()
	for index: int in mini(LOOKED_AT, ids.size()):
		_next = (_next + 1) % ids.size()
		_look_at(state, state.craters[ids[_next]])


## Un rayon connu négatif : ce joueur sait qu'il est rebouché.
func _look_at(state: Match, crater: Crater) -> void:
	if not crater.is_filled and (
		state.time - crater.time > state.balance.crater_life
		or _is_built(state, crater.position, state.balance.building_radius)
	):
		crater.is_filled = true
	var witnesses: Array[int] = []
	for player_id: int in state.players:
		var known: float = crater.known.get(player_id, 0.0)
		if (
			(known >= 0.0 if crater.is_filled else known != crater.radius)
			and FogOfWar.sees(state, player_id, crater.position)
		):
			witnesses.append(player_id)
	if not crater.is_filled:
		_tell(state, crater, witnesses, false)
		return
	# Celui qui n'est jamais venu apprend au moins que les arbres sont tombés.
	for player_id: int in witnesses:
		if not crater.trees.is_empty():
			_tell(state, crater, [player_id], false)
	if not witnesses.is_empty():
		state.emit_event(MatchEvent.create(FILLED, {"crater_id": crater.id}), witnesses)
	for player_id: int in witnesses:
		crater.known[player_id] = -1.0
	if state.players.keys().all(func(player_id: int) -> bool:
		return crater.known.get(player_id, -1.0 if crater.trees.is_empty() else 0.0) < 0.0
	):
		for tree: int in crater.trees:
			state.shelled.erase(tree)
		state.craters.erase(crater.id)


static func _tell(
	state: Match, crater: Crater, audience: Array[int], is_fresh: bool
) -> void:
	for player_id: int in audience:
		crater.known[player_id] = crater.radius
	_send(state, crater, crater.radius, audience, is_fresh)


static func _send(
	state: Match, crater: Crater, radius: float, audience: Array[int], is_fresh: bool
) -> void:
	if audience.is_empty() or radius < 0.0:
		return
	state.emit_event(MatchEvent.create(MADE, {
		"crater_id": crater.id, "position": crater.position, "radius": radius,
		Woodcutting.TREES: crater.trees.duplicate(), "is_fresh": is_fresh,
	}), audience)


static func _crater_at(state: Match, place: Vector2) -> Crater:
	for crater: Crater in state.craters.values():
		if not crater.is_filled and crater.position.distance_to(place) < crater.radius:
			return crater
	return null


static func _fill_oldest(state: Match) -> void:
	var oldest: Crater = null
	for crater: Crater in state.craters.values():
		if not crater.is_filled and (oldest == null or crater.time < oldest.time):
			oldest = crater
	if oldest != null:
		oldest.is_filled = true


## Ni dans l'eau, ni sous un bâtiment ou une route.
static func _can_dig(state: Match, place: Vector2) -> bool:
	return (
		state.map.height_at(place) > state.balance.crater_lowest_ground
		and not _is_built(state, place, state.balance.building_radius + state.balance.crater_max_radius)
	)


static func _is_built(state: Match, place: Vector2, room: float) -> bool:
	for built: Vector2 in RegrowthSystem.built_places(state):
		if built.distance_to(place) < room:
			return true
	for port: Port in state.ports.values():
		if port.position.distance_to(place) > state.balance.harvest_range * 2.0:
			continue
		for road: PackedVector2Array in port.roads:
			for index: int in road.size() - 1:
				var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(
					place, road[index], road[index + 1]
				)
				if nearest.distance_to(place) < state.balance.crater_max_radius:
					return true
	return false
