class_name DerelictSystem
extends GameSystem
## Des navires abandonnés attendent en mer dès le début, autant autour de chaque port de départ
## et aux mêmes distances. Le premier navire qui s'arrête à côté emporte ce qu'ils gardent. Un
## joueur se souvient de ceux qu'il a vus : il n'apprend qu'un autre les a vidés qu'en y
## retournant.

## Envoyé au joueur qui vient d'en vider un, ou d'en prendre ce que sa cale pouvait porter.
const EXPLORED: StringName = &"derelict_explored"

## Endroits essayés pour chacun.
const TRIES: int = 400
## Un détour plus long que cette part de la distance ne serait pas équitable.
const DETOUR: float = 1.3
## Absorbe les arrondis du compte.
const MARGIN: float = 0.0001


func setup(state: Match, config: MatchConfig) -> void:
	if not state.map.has_derelicts:
		return
	for distance: float in state.balance.derelict_distances:
		var places: PackedVector2Array = []
		for port: Vector2 in config.start_ports:
			var place: Vector2 = _find_place(state, config, port, distance, places)
			if place != Vector2.INF:
				places.append(place)
		# Tous les joueurs en ont un à cette distance, ou aucun.
		if places.size() == config.start_ports.size():
			for place: Vector2 in places:
				add(state, place)


## Pose une épave, garnie au hasard.
static func add(state: Match, place: Vector2) -> Derelict:
	var derelict := Derelict.new()
	derelict.id = state.new_id()
	derelict.position = place
	derelict.heading = randf() * TAU
	for _load: int in randi_range(state.balance.derelict_loads_min, state.balance.derelict_loads_max):
		derelict.contents.append(Derelict.FINDS.pick_random())
	state.derelicts[derelict.id] = derelict
	return derelict


static func _find_place(
	state: Match, config: MatchConfig, port: Vector2, distance: float, others: PackedVector2Array
) -> Vector2:
	var balance: Balance = state.balance
	var taken: PackedVector2Array = others.duplicate()
	for derelict: Derelict in state.derelicts.values():
		taken.append(derelict.position)
	for _try: int in TRIES:
		var place: Vector2 = port + Vector2.from_angle(randf() * TAU) * distance
		if not state.map.bounds.grow(-balance.derelict_edge).has_point(place) or (
			state.map.is_land(place)
			or state.map.closest_coast_point(place).distance_to(place) < balance.derelict_coast
		):
			continue
		var is_free: bool = true
		for other: Vector2 in taken:
			is_free = is_free and other.distance_to(place) >= balance.derelict_spacing
		# Aussi près d'un autre joueur, elle ne serait à personne.
		for other: Vector2 in config.start_ports:
			is_free = is_free and (other == port or other.distance_to(place) > distance)
		if is_free and _sail(state, port, place) <= distance * DETOUR:
			return place
	return Vector2.INF


static func _sail(state: Match, port: Vector2, place: Vector2) -> float:
	var length: float = 0.0
	var from: Vector2 = port
	for point: Vector2 in state.navigation.find_route(port, place):
		length += from.distance_to(point)
		from = point
	return length if from.distance_to(place) < 1.0 else INF


func tick(state: Match, delta: float) -> void:
	for derelict: Derelict in state.derelicts.values():
		var ship: Ship = _explorer(state, derelict)
		var ship_id: int = 0 if ship == null else ship.id
		if ship_id != derelict.explorer_id:
			derelict.explorer_id = ship_id
			derelict.progress = 0.0
		if ship == null:
			continue
		derelict.progress += delta / state.balance.derelict_search_time
		if derelict.progress >= 1.0 - MARGIN:
			_empty(state, derelict, ship)
	for player_id: int in state.players:
		_remember(state, player_id)


## Celui qui a commencé, tant qu'il reste. Sinon un navire arrêté à portée, avec de la place à
## bord, ou null.
func _explorer(state: Match, derelict: Derelict) -> Ship:
	var found: Ship = null
	for ship: Ship in state.ships.values():
		if (
			not Neutral.is_neutral(ship.owner_id) and not ship.has_destination
			and ship.has_room(state.balance)
			and ship.position.distance_to(derelict.position) <= state.balance.derelict_search_range
		):
			if ship.id == derelict.explorer_id:
				return ship
			if found == null:
				found = ship
	return found


## Ce qui ne tient pas dans la cale reste dans l'épave.
func _empty(state: Match, derelict: Derelict, ship: Ship) -> void:
	var loads: Dictionary[int, int] = {}
	for goods: int in derelict.contents.duplicate():
		if ship.room_for(state.balance, goods) > 0:
			ship.hold.append(goods)
			derelict.contents.erase(goods)
			loads[goods] = loads.get(goods, 0) + 1
	derelict.progress = 0.0
	derelict.explorer_id = 0
	if derelict.contents.is_empty():
		state.derelicts.erase(derelict.id)
	state.emit_event(MatchEvent.create(EXPLORED, {
		"position": derelict.position, "loads": loads, "left": derelict.contents.size(),
	}), [ship.owner_id])


## Il oublie une épave quand il voit qu'elle n'est plus là.
func _remember(state: Match, player_id: int) -> void:
	var known: Dictionary = state.known_derelicts.get_or_add(player_id, {})
	for derelict: Derelict in state.derelicts.values():
		if not known.has(derelict.id) and FogOfWar.sees(state, player_id, derelict.position):
			known[derelict.id] = derelict
	for id: int in known.keys():
		if not state.derelicts.has(id) and FogOfWar.sees(
			state, player_id, (known[id] as Derelict).position
		):
			known.erase(id)


## Ce qu'un joueur sait des épaves. Seul celui qui explore en voit l'avancement.
static func seen_by(state: Match, player_id: int) -> Dictionary[int, Derelict]:
	var seen: Dictionary[int, Derelict] = {}
	for derelict: Derelict in state.known_derelicts.get(player_id, {}).values():
		var explorer: Ship = state.ships.get(derelict.explorer_id)
		seen[derelict.id] = Derelict.from_dict(
			derelict.to_dict(explorer != null and explorer.owner_id == player_id)
		)
	return seen
