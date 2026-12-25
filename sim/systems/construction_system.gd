class_name ConstructionSystem
extends GameSystem
## Un port construit un navire à la fois. Sa place dans la flotte est réservée et
## son prix payé dès le début ; annuler rend les deux.

const BUILD: StringName = &"build_ship"
const CANCEL: StringName = &"cancel_build"

## Absorbe les arrondis du compte à rebours.
const TIME_MARGIN: float = 0.001
const PLACES_AROUND: int = 8
## Du port au navire neuf, pour qu'il ne sorte pas sous le quai.
const LAUNCH_DISTANCE: float = 18.0


static func build_order(port_id: int) -> Order:
	return Order.create(BUILD, [], Vector2.ZERO, port_id)


static func fleet_full_text(max_ships: int) -> String:
	return "Flotte pleine : %d navire%s au maximum" % [max_ships, "s" if max_ships > 1 else ""]


static func cancel_order(port_id: int) -> Order:
	return Order.create(CANCEL, [], Vector2.ZERO, port_id)


func order_types() -> Array[StringName]:
	return [BUILD, CANCEL]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	var port: Port = state.ports.get(order.target_id)
	if port == null or port.owner_id != player_id:
		return "Ce port n'est pas à vous"
	if order.type == CANCEL:
		return "" if port.is_building() else "Aucun navire en construction"
	if port.is_building():
		return "Ce port construit déjà un navire"
	if not state.has_fleet_room(player_id):
		return fleet_full_text(state.players[player_id].max_ships)
	var lacking: Dictionary[int, int] = Cost.missing(
		state.ports_of(player_id), _cost(state, player_id)
	)
	return "" if lacking.is_empty() else "Il manque %s" % Cost.text(lacking)


func apply_order(state: Match, player_id: int, order: Order) -> void:
	var port: Port = state.ports[order.target_id]
	if order.type == CANCEL:
		port.build_time_left = 0.0
		Cost.give_back(state.ports, port.build_payment)
		port.build_payment = {}
		RoadSystem.release(state, port, Building.SHIPYARD)
		return
	port.build_duration = port.ship_build_time(state.balance)
	port.build_time_left = port.build_duration
	# Le port qui construit paie d'abord avec son propre stock.
	port.build_payment = Cost.take(
		state.ports_of(player_id, port.id), _cost(state, player_id)
	)
	RoadSystem.send(state, port, Building.SHIPYARD, _cost(state, player_id))


func _cost(state: Match, player_id: int) -> Dictionary[int, int]:
	return Cost.for_faction(state.balance.ship_cost, state.players[player_id].faction)


func tick(state: Match, delta: float) -> void:
	for port: Port in state.ports.values():
		if not port.is_building() or RoadSystem.is_awaited(state, port, Building.SHIPYARD):
			continue
		port.build_time_left -= delta
		if port.build_time_left <= TIME_MARGIN:
			port.build_time_left = 0.0
			port.build_payment = {}
			RoadSystem.release(state, port, Building.SHIPYARD)
			var place: Vector2 = _launch_place(state, port)
			state.add_ship(
				port.owner_id, place, port.position.angle_to_point(place), ShipClass.SMALL
			)


## En mer devant le port, à côté des navires déjà là s'il reste une place libre.
func _launch_place(state: Match, port: Port) -> Vector2:
	var shore: Vector2 = state.navigation.nearest_navigable(port.position)
	var seaward: Vector2 = port.position.direction_to(shore)
	if seaward == Vector2.ZERO:
		seaward = Vector2.DOWN
	var front: Vector2 = state.navigation.nearest_navigable(
		port.position + seaward * LAUNCH_DISTANCE
	)
	if _is_free(state, front):
		return front
	for ring: int in [1, 2]:
		for index: int in PLACES_AROUND:
			var offset := Vector2.from_angle(TAU * index / PLACES_AROUND)
			var place: Vector2 = front + offset * ring * state.balance.formation_spacing
			if state.navigation.is_clear(front, place) and _is_free(state, place):
				return place
	return front


func _is_free(state: Match, place: Vector2) -> bool:
	for ship: Ship in state.ships.values():
		if ship.position.distance_to(place) < state.balance.formation_spacing * 0.9:
			return false
	return true
