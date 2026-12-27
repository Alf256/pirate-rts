class_name ModuleSystem
extends GameSystem
## Pose un module sur un navire, près d'un port de son propriétaire, contre des
## ressources. Chaque niveau du navire ouvre un emplacement ; un choix est définitif, sauf
## près d'un arsenal royal.
## L'effet s'applique dans `Balance`, qui donne les valeurs de chaque navire.

## Un ordre par module. Le mettre dans la cible le ferait prendre pour un navire.
const ORDERS: Dictionary[int, StringName] = {
	ShipModule.LARGE_HOLD: &"install_large_hold",
	ShipModule.REINFORCED_SAILS: &"install_reinforced_sails",
	ShipModule.GRAPNELS: &"install_grapnels",
	ShipModule.LONG_GUNS: &"install_long_guns",
	ShipModule.LIGHT_CARRIAGES: &"install_light_carriages",
	ShipModule.DOUBLED_HULL: &"install_doubled_hull",
	ShipModule.LARGE_RUDDER: &"install_large_rudder",
}


static func install_order(ship_id: int, module: int) -> Order:
	return Order.create(ORDERS[module], [ship_id])


## Le port le plus proche qui peut équiper ce navire, ou null.
static func port_near(balance: Balance, ship: Ship, ports: Array[Port]) -> Port:
	var nearest: Port = null
	var reach: float = balance.port_repair_range
	for port: Port in ports:
		var distance: float = port.position.distance_to(ship.position)
		if distance <= reach:
			reach = distance
			nearest = port
	return nearest


## Prix de ce module pour ce navire, moins cher près d'un arsenal royal.
static func price(
	balance: Balance, ship: Ship, module: int, ports: Array[Port], faction: int
) -> Dictionary[int, int]:
	return UniqueBuilding.module_price(
		balance, Cost.for_faction(balance.module_cost[module], faction),
		UniqueBuilding.arsenal_level(balance, ship, ports)
	)


## Raison pour laquelle ce navire ne peut pas perdre sa grande cale, ou vide.
static func swap_refusal(balance: Balance, ship: Ship, module: int, faction: int) -> String:
	var old: int = ship.modules[ShipModule.replaced_index(ship, module, faction)]
	if old == ShipModule.LARGE_HOLD and (
		ship.used_holds(balance) > balance.holds_of(ship) - balance.large_hold
	):
		return "Déchargez d'abord sa grande cale"
	return ""


func order_types() -> Array[StringName]:
	return ORDERS.values()


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	if order.ship_ids.size() != 1:
		return "Il faut choisir un seul navire"
	var ship: Ship = state.ships[order.ship_ids[0]]
	if ship.is_raft:
		return "Reconstruisez d'abord ce navire"
	var faction: int = state.players[player_id].faction
	var module: int = ORDERS.find_key(order.type)
	var is_swap: bool = module in ShipModule.swaps(ship, faction)
	if not is_swap and module not in ShipModule.open_choices(ship, faction):
		return "Ce navire ne peut pas recevoir ce module"
	var ports: Array[Port] = state.ports_of(player_id)
	if port_near(state.balance, ship, ports) == null:
		return "Le navire doit être près d'un de vos ports"
	if is_swap:
		if UniqueBuilding.arsenal_level(state.balance, ship, ports) == 0:
			return "Il faut un arsenal royal pour changer un module"
		var refusal: String = swap_refusal(state.balance, ship, module, faction)
		if not refusal.is_empty():
			return refusal
	return Cost.refusal(
		state.balance, ports, price(state.balance, ship, module, ports, faction)
	)


func apply_order(state: Match, player_id: int, order: Order) -> void:
	var balance: Balance = state.balance
	var ship: Ship = state.ships[order.ship_ids[0]]
	var module: int = ORDERS.find_key(order.type)
	var faction: int = state.players[player_id].faction
	var ports: Array[Port] = state.ports_of(player_id)
	var port: Port = port_near(balance, ship, ports)
	Cost.pay(
		balance, state.ports_of(player_id, port.id), price(balance, ship, module, ports, faction)
	)
	var max_hull: float = balance.max_hull_of(ship)
	if module in ShipModule.open_choices(ship, faction):
		ship.modules.append(module)
	else:
		ship.modules[ShipModule.replaced_index(ship, module, faction)] = module
	# Une coque plus solide arrive avec ses nouveaux points ; une plus légère perd les siens
	# sans jamais couler le navire.
	var gain: float = balance.max_hull_of(ship) - max_hull
	ship.hull = minf(ship.hull + maxf(gain, 0.0), balance.max_hull_of(ship))
