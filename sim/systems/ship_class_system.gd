class_name ShipClassSystem
extends GameSystem
## Un petit navire assez expérimenté devient un gros navire, près d'un port de son
## propriétaire, contre des ressources. Le choix est définitif. Il garde son nom, son
## expérience et ses modules.

## Un ordre par classe, comme pour les modules.
const ORDERS: Dictionary[int, StringName] = {
	ShipClass.FRIGATE: &"become_frigate",
	ShipClass.GALLEON: &"become_galleon",
	ShipClass.SHIP_OF_THE_LINE: &"become_ship_of_the_line",
	ShipClass.WHALER: &"become_whaler",
}


static func choose_order(ship_id: int, ship_class: int) -> Order:
	return Order.create(ORDERS[ship_class], [ship_id])


## Points d'expérience qui manquent à ce petit navire pour choisir sa classe.
static func missing_experience(balance: Balance, ship: Ship) -> int:
	return maxi(balance.class_experience - ship.experience, 0)


func order_types() -> Array[StringName]:
	return ORDERS.values()


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	if order.ship_ids.size() != 1:
		return "Il faut choisir un seul navire"
	var ship: Ship = state.ships[order.ship_ids[0]]
	if ship.is_flagship:
		return "Le navire amiral garde son type"
	if ship.is_pirogue():
		return "Une pirogue ne change pas de classe"
	if ship.ship_class != ShipClass.SMALL:
		return "Ce navire a déjà sa classe"
	var missing: int = missing_experience(state.balance, ship)
	if missing > 0:
		return "Il lui manque %d point%s d'expérience" % [missing, "s" if missing > 1 else ""]
	var port: Port = ModuleSystem.port_near(state.balance, ship, state.ports_of(player_id))
	if port == null:
		return "Le navire doit être près d'un de vos ports"
	return Cost.refusal(state.balance, port, _price(state, player_id, order))


func apply_order(state: Match, player_id: int, order: Order) -> void:
	var balance: Balance = state.balance
	var ship: Ship = state.ships[order.ship_ids[0]]
	var port: Port = ModuleSystem.port_near(balance, ship, state.ports_of(player_id))
	Cost.pay(balance, port, _price(state, player_id, order))
	var max_hull: float = balance.max_hull_of(ship)
	ship.ship_class = ORDERS.find_key(order.type)
	ship.update_level(balance)
	_unload_guns(balance, ship, port)
	# La coque plus grande arrive avec ses nouveaux points.
	ship.hull += balance.max_hull_of(ship) - max_hull


## Un baleinier ne porte aucun canon : ceux du petit navire et ses boulets restent au port. Sa
## poudre est perdue.
func _unload_guns(balance: Balance, ship: Ship, port: Port) -> void:
	if balance.gun_limit_of(ship) > 0:
		return
	for gun: int in ship.guns.keys():
		port.store_arms(gun, ship.guns[gun])
	for kind: int in ship.shots.keys():
		port.store_arms(kind, ship.shots[kind])
	ship.guns.clear()
	ship.shots.clear()
	ship.powder = 0


func _price(state: Match, player_id: int, order: Order) -> Dictionary[int, int]:
	return Cost.for_faction(
		state.balance.class_cost_of(player_id, ORDERS.find_key(order.type)),
		state.players[player_id].faction
	)
