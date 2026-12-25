class_name ModuleSystem
extends GameSystem
## Pose un module sur un navire, près d'un port de son propriétaire, contre des
## ressources. Chaque niveau du navire ouvre un emplacement ; un choix est définitif.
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


func order_types() -> Array[StringName]:
	return ORDERS.values()


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	if order.ship_ids.size() != 1:
		return "Il faut choisir un seul navire"
	var ship: Ship = state.ships[order.ship_ids[0]]
	if ship.is_raft:
		return "Reconstruis d'abord ce navire"
	var faction: int = state.players[player_id].faction
	var module: int = ORDERS.find_key(order.type)
	if module not in ShipModule.open_choices(ship, faction):
		return "Ce navire ne peut pas recevoir ce module"
	var ports: Array[Port] = state.ports_of(player_id)
	if port_near(state.balance, ship, ports) == null:
		return "Le navire doit être près d'un de vos ports"
	var lacking: Dictionary[int, int] = Cost.missing(
		ports, Cost.for_faction(state.balance.module_cost[module], faction)
	)
	return "" if lacking.is_empty() else "Il manque %s" % Cost.text(lacking)


func apply_order(state: Match, player_id: int, order: Order) -> void:
	var balance: Balance = state.balance
	var ship: Ship = state.ships[order.ship_ids[0]]
	var module: int = ORDERS.find_key(order.type)
	var port: Port = port_near(balance, ship, state.ports_of(player_id))
	Cost.take(state.ports_of(player_id, port.id), Cost.for_faction(
		balance.module_cost[module], state.players[player_id].faction
	))
	var max_hull: float = balance.max_hull_of(ship)
	ship.modules.append(module)
	# Une coque plus solide arrive avec ses nouveaux points.
	ship.hull += balance.max_hull_of(ship) - max_hull
