class_name RefiningSystem
extends GameSystem
## Une distillerie, un atelier de toile ou une poudrière transforme seul le stock de
## son port. Les ressources sont prises à la fin, quand la cargaison est prête : rien
## n'est perdu si le travail s'arrête, et il reprend où il en était.

## La cible est le port, `goods` est la ressource fabriquée.
const PAUSE: StringName = &"pause_refining"
const RESUME: StringName = &"resume_refining"

## Absorbe les arrondis du compte à rebours.
const TIME_MARGIN: float = 0.001


static func pause_order(port_id: int, product: int) -> Order:
	return _order(PAUSE, port_id, product)


static func resume_order(port_id: int, product: int) -> Order:
	return _order(RESUME, port_id, product)


## Ce qui manque au stock du port pour une cargaison.
static func missing(
	port: Port, product: int, balance: Balance, faction: int
) -> Dictionary[int, int]:
	return Cost.missing([port], balance.recipe(product, faction))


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
			if _can_work(state, port, product, faction):
				time_left -= delta
				if time_left <= TIME_MARGIN:
					Cost.take([port], state.balance.recipe(product, faction))
					port.add_goods(product)
					time_left = whole_time
			port.refining[product] = time_left


func _can_work(state: Match, port: Port, product: int, faction: int) -> bool:
	return (
		product not in port.paused_products
		and has_room(port, product, state.balance)
		and missing(port, product, state.balance, faction).is_empty()
	)


static func _order(type: StringName, port_id: int, product: int) -> Order:
	var order: Order = Order.create(type, [], Vector2.ZERO, port_id)
	order.goods = product
	return order
