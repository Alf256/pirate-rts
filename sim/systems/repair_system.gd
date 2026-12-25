class_name RepairSystem
extends GameSystem
## Près d'un de ses ports, un navire se répare tout seul, très lentement. Sur ordre,
## il rejoint le port le plus proche et se répare vite, contre des ressources. Elles
## se paient au fur et à mesure : une réparation interrompue ne coûte que ce qui a
## été réparé.

const REPAIR: StringName = &"repair"

## Absorbe les arrondis du compte.
const MARGIN: float = 0.001


static func repair_order(ship_ids: Array[int]) -> Order:
	return Order.create(REPAIR, ship_ids)


static func is_damaged(balance: Balance, ship: Ship) -> bool:
	return ship.hull < balance.max_hull_of(ship)


func order_types() -> Array[StringName]:
	return [REPAIR]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	if order.ship_ids.is_empty():
		return "Aucun navire sélectionné"
	var damaged: Array[int] = order.ship_ids.filter(
		func(id: int) -> bool: return is_damaged(state.balance, state.ships[id])
	)
	if damaged.is_empty():
		return "Coque intacte"
	if state.ports_of(player_id).is_empty():
		return "Il faut un port pour réparer"
	if damaged.any(func(id: int) -> bool: return state.ships[id].repair_credit > MARGIN):
		return ""
	return Cost.refusal(state.balance, state.ports_of(player_id), state.balance.repair_cost)


func apply_order(state: Match, player_id: int, order: Order) -> void:
	for ship_id: int in order.ship_ids:
		var ship: Ship = state.ships[ship_id]
		if not is_damaged(state.balance, ship):
			continue
		ship.cancel_orders()
		ship.is_repair_ordered = true
		if _port_nearby(state, ship) == null:
			ship.has_destination = true
			ship.destination = state.navigation.nearest_navigable(
				_nearest_port(state, player_id, ship.position).position
			)


func tick(state: Match, delta: float) -> void:
	var balance: Balance = state.balance
	for ship: Ship in state.ships.values():
		ship.is_repairing = false
		if not is_damaged(balance, ship):
			ship.is_repair_ordered = false
			continue
		# Une coque vide ne se répare pas : ce navire coule à la fin du pas.
		var port: Port = _port_nearby(state, ship) if ship.hull > 0.0 else null
		if port == null:
			continue
		ship.is_repairing = true
		if ship.is_repair_ordered:
			ship.has_destination = false
			_repair_for_goods(state, ship, port, delta)
		else:
			_mend(balance, ship, balance.port_repair_per_second * delta)
		if not is_damaged(balance, ship):
			UniqueBuilding.rest_crew(ship, port)


func _repair_for_goods(state: Match, ship: Ship, port: Port, delta: float) -> void:
	var balance: Balance = state.balance
	if ship.repair_credit <= MARGIN:
		var ports: Array[Port] = state.ports_of(ship.owner_id, port.id)
		var times: int = Cost.times_at_once(
			balance, ports, balance.repair_cost, balance.repairs_needed(ship)
		)
		if times == 0:
			ship.is_repair_ordered = false
			return
		Cost.pay(balance, ports, Cost.repeated(balance.repair_cost, times))
		ship.repair_credit = balance.repair_hull_of(ship.owner_id) * times
	var before: float = ship.hull
	_mend(balance, ship, minf(balance.paid_repair_per_second * delta, ship.repair_credit))
	ship.repair_credit -= ship.hull - before


func _mend(balance: Balance, ship: Ship, amount: float) -> void:
	ship.hull = minf(ship.hull + amount, balance.max_hull_of(ship))


## Le port le plus proche de ce navire s'il est à portée de réparation, ou null.
func _port_nearby(state: Match, ship: Ship) -> Port:
	var port: Port = _nearest_port(state, ship.owner_id, ship.position)
	if port == null or port.position.distance_to(ship.position) > state.balance.port_repair_range:
		return null
	return port


func _nearest_port(state: Match, player_id: int, place: Vector2) -> Port:
	var nearest: Port = null
	for port: Port in state.ports_of(player_id):
		if nearest == null or (
			port.position.distance_to(place) < nearest.position.distance_to(place)
		):
			nearest = port
	return nearest
