class_name RefiningSystem
extends GameSystem
## Une distillerie, un atelier de toile ou une poudrière transforme seul le stock de
## son port. Des porteurs y apportent les ressources, puis le travail commence. Arrêté,
## il reprend où il en était. La nuit les arrête tous, jusqu'à l'aurore. `RoadSystem` rend les ressources d'un atelier perdu.

## La cible est le port, `goods` est la ressource fabriquée.
const PAUSE: StringName = &"pause_refining"
const RESUME: StringName = &"resume_refining"

## Absorbe les arrondis du compte à rebours.
const TIME_MARGIN: float = 0.001


static func pause_order(port_id: int, product: int) -> Order:
	return _order(PAUSE, port_id, product)


static func resume_order(port_id: int, product: int) -> Order:
	return _order(RESUME, port_id, product)


## Ce qui manque au stock du port pour une cargaison. `ports` : tous ceux du joueur, qui
## gardent le bois de leur première scierie.
static func missing(
	port: Port, product: int, balance: Balance, faction: int, ports: Array[Port]
) -> Dictionary[int, int]:
	var recipe: Dictionary[int, int] = balance.recipe(product, faction)
	var lacking: Dictionary[int, int] = Cost.missing([port], recipe)
	if lacking.is_empty() and Sawmill.is_breaking_reserve(balance, ports, recipe):
		lacking[Goods.WOOD] = recipe[Goods.WOOD]
	return lacking


static func has_room(port: Port, product: int, balance: Balance) -> bool:
	return port.stock_of(product) < port.stockpile_limit(balance)


func order_types() -> Array[StringName]:
	return [PAUSE, RESUME]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	var port: Port = state.ports.get(order.target_id)
	if port == null or port.owner_id != player_id:
		return "Ce port n'est pas à vous"
	if order.goods not in port.products():
		return "Ce port ne fabrique pas cette ressource"
	return ""


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	var port: Port = state.ports[order.target_id]
	port.paused_products.erase(order.goods)
	if order.type == PAUSE:
		port.paused_products.append(order.goods)


func tick(state: Match, delta: float) -> void:
	for port: Port in state.ports.values():
		var faction: int = state.players[port.owner_id].faction
		for product: int in port.products():
			var whole_time: float = port.refining_time(state.balance, product)
			# Un bâtiment amélioré n'attend pas plus que son nouveau temps.
			var time_left: float = minf(port.refining.get(product, whole_time), whole_time)
			var porters: Porters = state.porters_for(port, Building.PRODUCTS.find_key(product))
			if porters != null and _is_wanted(state, port, product):
				if porters.is_delivered:
					time_left -= delta
				elif porters.cargo.is_empty() and (
					missing(
						port, product, state.balance, faction, state.ports_of(port.owner_id)
					).is_empty()
				):
					var recipe: Dictionary[int, int] = state.balance.recipe(product, faction)
					Cost.take([port], recipe)
					RoadSystem.send(state, port, porters.building, recipe)
				if time_left <= TIME_MARGIN:
					porters.unload()
					port.add_goods(product)
					QuestSystem.advance(state, port.owner_id, QuestKind.Goal.PRODUCE, product)
					time_left = whole_time
			port.refining[product] = time_left


func _is_wanted(state: Match, port: Port, product: int) -> bool:
	return (
		product not in port.paused_products and has_room(port, product, state.balance)
		and DayCycle.is_work_time(state.balance, state.time)
	)


static func _order(type: StringName, port_id: int, product: int) -> Order:
	var order: Order = Order.create(type, [], Vector2.ZERO, port_id)
	order.goods = product
	return order
