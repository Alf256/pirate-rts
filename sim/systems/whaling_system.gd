class_name WhalingSystem
extends GameSystem
## Les baleines et leur chasse. Elles naissent au large, à une place qui ne dépend
## d'aucun navire. Un baleinier envoyé sur l'une d'elles la suit et la harponne dès
## qu'il est à portée. Elle ne réagit qu'à ses harpons, et une baleine harponnée n'est
## montrée qu'à ceux qui voient son chasseur : elle ne trahit donc jamais un navire.

const HUNT: StringName = &"hunt"

## Envoyés au propriétaire du baleinier.
const CAUGHT: StringName = &"whale_caught"
const ESCAPED: StringName = &"whale_escaped"

const MAX_TRIES: int = 200
## Une baleine regarde la mer à cette distance devant elle, pour éviter les côtes.
const LOOK_AHEAD: float = 30.0

var _last_id: int = 0


static func hunt_order(ship_ids: Array[int], whale_id: int) -> Order:
	return Order.create(HUNT, ship_ids, Vector2.ZERO, whale_id)


func order_types() -> Array[StringName]:
	return [HUNT]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	if order.ship_ids.is_empty():
		return "Aucun navire sélectionné"
	var whalers: Array[int] = order.ship_ids.filter(func(id: int) -> bool:
		return state.ships[id].ship_class == ShipClass.WHALER
	)
	if whalers.is_empty():
		return "Seul un baleinier peut chasser la baleine"
	var whale: Whale = state.whales.get(order.target_id)
	if whale == null or not FogOfWar.sees_whale(state, player_id, whale):
		return "La baleine a plongé"
	if whale.hunter_id != 0 and whale.hunter_id not in whalers:
		return "Un autre baleinier la harponne déjà"
	if whalers.all(func(id: int) -> bool: return not state.ships[id].has_room(state.balance)):
		return "La cale est pleine"
	return ""


## Les autres navires du groupe, et les baleiniers pleins, gardent leur ordre en cours.
func apply_order(state: Match, _player_id: int, order: Order) -> void:
	for ship_id: int in order.ship_ids:
		var ship: Ship = state.ships[ship_id]
		if (
			ship.ship_class == ShipClass.WHALER and ship.has_room(state.balance)
			and ship.hunt_target_id != order.target_id
		):
			ship.cancel_orders()
			ship.hunt_target_id = order.target_id


func tick(state: Match, delta: float) -> void:
	_populate(state, delta)
	for ship: Ship in state.ships.values():
		if ship.hunt_target_id != 0:
			_chase(state, ship)
	for whale: Whale in state.whales.values():
		if whale.hunter_id != 0:
			_harpoon(state, whale, delta)
		if state.whales.has(whale.id):
			_breathe(state.balance, whale, delta)
			_swim(state, whale, delta)


## Pose une baleine en surface.
func add_whale(state: Match, place: Vector2) -> Whale:
	var whale := Whale.new()
	_last_id -= 1
	whale.id = _last_id
	whale.position = place
	whale.home = place
	whale.heading = randf() * TAU
	whale.phase_left = _surface_time(state.balance)
	state.whales[whale.id] = whale
	return whale


## Une prise fait naître une autre baleine plus tard. Celles qui n'ont pas trouvé de
## place réessaient au pas suivant.
func _populate(state: Match, delta: float) -> void:
	for index: int in range(state.whales_due.size() - 1, -1, -1):
		state.whales_due[index] -= delta
	if not state.map.has_weather:
		return
	if state.whales.is_empty() and state.whales_due.is_empty():
		state.whales_due.resize(state.balance.whale_count)
	for index: int in range(state.whales_due.size() - 1, -1, -1):
		if state.whales_due[index] <= 0.0:
			var place: Variant = _open_sea_place(state)
			if place != null:
				state.whales_due.remove_at(index)
				add_whale(state, place as Vector2)


func _open_sea_place(state: Match) -> Variant:
	var balance: Balance = state.balance
	var area: Rect2 = state.map.bounds.grow(-balance.whale_edge_margin)
	for _try: int in MAX_TRIES:
		var place: Vector2 = area.position + area.size * Vector2(randf(), randf())
		if state.whales.values().any(func(other: Whale) -> bool:
			return other.position.distance_to(place) < balance.whale_spacing
		):
			continue
		if state.map.is_land(place):
			continue
		if state.map.islands.is_empty() or (
			state.map.closest_coast_point(place).distance_to(place) >= balance.whale_coast_distance
		):
			return place
	return null


func _chase(state: Match, ship: Ship) -> void:
	var whale: Whale = state.whales.get(ship.hunt_target_id)
	var is_taken: bool = whale != null and whale.hunter_id not in [0, ship.id]
	if whale == null or is_taken or not FogOfWar.sees_whale(state, ship.owner_id, whale):
		# Il va jusqu'au dernier endroit où il l'a vue.
		ship.hunt_target_id = 0
		return
	var distance: float = ship.position.distance_to(whale.position)
	ship.has_destination = distance > state.balance.whale_approach
	ship.destination = state.navigation.nearest_navigable(whale.position)
	if whale.hunter_id == 0 and not whale.is_under and distance <= state.balance.harpoon_range:
		whale.hunter_id = ship.id
		whale.time_loose = 0.0
		whale.phase_left = state.balance.whale_flight_surface_time


func _harpoon(state: Match, whale: Whale, delta: float) -> void:
	var balance: Balance = state.balance
	var hunter: Ship = state.ships.get(whale.hunter_id)
	if hunter == null:
		_let_go(state, whale, 0)
		return
	if hunter.hunt_target_id != whale.id or (
		hunter.position.distance_to(whale.position) > balance.harpoon_range
	):
		whale.time_loose += delta
		if whale.time_loose >= balance.whale_escape_time:
			_let_go(state, whale, hunter.owner_id)
		return
	whale.time_loose = 0.0
	whale.progress += delta / balance.whale_hunt_time
	# La marge absorbe les arrondis du compte.
	if whale.progress > 0.999:
		_catch(state, whale, hunter)


func _let_go(state: Match, whale: Whale, player_id: int) -> void:
	for ship: Ship in state.ships.values():
		if ship.hunt_target_id == whale.id:
			ship.hunt_target_id = 0
			ship.has_destination = false
	whale.hunter_id = 0
	whale.progress = 0.0
	whale.time_loose = 0.0
	whale.home = whale.position
	whale.is_under = true
	whale.phase_left = _dive_time(state.balance)
	if player_id != 0:
		state.emit_event(MatchEvent.create(ESCAPED), [player_id])


## Ce qui ne tient pas dans la cale est perdu.
func _catch(state: Match, whale: Whale, hunter: Ship) -> void:
	var count: int = 0
	while count < state.balance.whale_oil and hunter.has_room(state.balance):
		hunter.hold.append(Goods.WHALE_OIL)
		count += 1
	state.whales.erase(whale.id)
	state.whales_due.append(state.balance.whale_return_time)
	hunter.hunt_target_id = 0
	hunter.has_destination = false
	state.emit_event(MatchEvent.create(CAUGHT, {"count": count}), [hunter.owner_id])
	QuestSystem.advance(state, hunter.owner_id, QuestKind.Goal.WHALE)


## Harponnée, elle plonge plus souvent, mais jamais longtemps.
func _breathe(balance: Balance, whale: Whale, delta: float) -> void:
	whale.phase_left -= delta
	if whale.phase_left > 0.0:
		return
	whale.is_under = not whale.is_under
	if whale.hunter_id != 0:
		whale.phase_left = (
			balance.whale_flight_dive_time if whale.is_under else balance.whale_flight_surface_time
		)
	else:
		whale.phase_left = _dive_time(balance) if whale.is_under else _surface_time(balance)


func _swim(state: Match, whale: Whale, delta: float) -> void:
	var balance: Balance = state.balance
	var speed: float = balance.whale_speed
	var turn: float = balance.whale_turn_rate
	var wanted: float = whale.heading + PI / 2.0
	if whale.position.distance_to(whale.home) > balance.whale_roaming:
		wanted = whale.position.angle_to_point(whale.home)
	var hunter: Ship = state.ships.get(whale.hunter_id)
	if hunter != null:
		speed = balance.whale_flight_speed
		turn = balance.whale_flight_turn_rate
		wanted = hunter.position.angle_to_point(whale.position)
	wanted = _clear_heading(state, whale.position, wanted)
	whale.heading = rotate_toward(whale.heading, wanted, turn * delta)
	var next: Vector2 = whale.position + Vector2.from_angle(whale.heading) * speed * delta
	if state.navigation.is_navigable(next):
		whale.position = next


## Le cap libre le plus proche de celui voulu.
func _clear_heading(state: Match, from: Vector2, wanted: float) -> float:
	for step: int in 5:
		for side: float in [1.0, -1.0]:
			var heading: float = wanted + side * step * PI / 4.0
			if state.navigation.is_navigable(from + Vector2.from_angle(heading) * LOOK_AHEAD):
				return heading
	return wanted


func _surface_time(balance: Balance) -> float:
	return randf_range(balance.whale_surface_min, balance.whale_surface_max)


func _dive_time(balance: Balance) -> float:
	return randf_range(balance.whale_dive_min, balance.whale_dive_max)
