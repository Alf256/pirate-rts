class_name HarvestSystem
extends GameSystem
## Les colons vont du port au gisement choisi, y récoltent, puis rapportent une
## cargaison. Ils ne partent que si elle aura sa place dans le stock. Un port a
## une unité par niveau et par maison.

const ASSIGN: StringName = &"assign_settlers"

## Absorbe les arrondis du compte à rebours.
const TIME_MARGIN: float = 0.001


static func assign_order(settlers_id: int, goods: int) -> Order:
	var order: Order = Order.create(ASSIGN, [], Vector2.ZERO, settlers_id)
	order.goods = goods
	return order


func order_types() -> Array[StringName]:
	return [ASSIGN]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	var settlers: Settlers = state.settlers.get(order.target_id)
	if settlers == null or settlers.owner_id != player_id:
		return "Ces colons ne sont pas à vous"
	if order.goods in state.ports[settlers.port_id].harvestable:
		return ""
	if order.goods != Goods.WOOD and not Faction.is_merchant(state.players[player_id].faction):
		return "Les colons pirates ne récoltent que du bois"
	return "Ce port n'a pas de gisement de cette ressource à portée"


## Un trajet commencé va à son terme : rien n'est perdu.
func apply_order(state: Match, _player_id: int, order: Order) -> void:
	state.settlers[order.target_id].goods = order.goods


func tick(state: Match, delta: float) -> void:
	for port: Port in state.ports.values():
		if state.settlers_of(port).size() < port.max_settlers():
			state.add_settlers(port)
	for settlers: Settlers in state.settlers.values():
		var port: Port = state.ports[settlers.port_id]
		if not settlers.is_travelling() and not _leave(state, settlers, port):
			continue
		settlers.time_left = maxf(settlers.time_left - delta, 0.0)
		_walk(state.balance, settlers, port)
		if settlers.time_left <= TIME_MARGIN and _has_room(state, port, settlers.trip_goods, 0):
			_deliver(state, settlers, port)


func _leave(state: Match, settlers: Settlers, port: Port) -> bool:
	if settlers.goods == Goods.NONE or settlers.is_busy():
		return false
	var underway: int = 0
	for other: Settlers in state.settlers_of(port):
		underway += int(other.trip_goods == settlers.goods)
	if not _has_room(state, port, settlers.goods, underway):
		return false
	settlers.trip_goods = settlers.goods
	settlers.time_left = state.balance.harvest_time_at(settlers.level)
	for deposit: Deposit in state.map.deposits_within(port.position, state.balance.harvest_range):
		if deposit.goods == settlers.goods:
			settlers.deposit_position = deposit.position
	return true


func _has_room(state: Match, port: Port, goods: int, underway: int) -> bool:
	return port.stock_of(goods) + underway < port.stockpile_limit(state.balance)


## Un gisement lointain laisse moins de temps sur place : la durée est la même.
func _walk(balance: Balance, settlers: Settlers, port: Port) -> void:
	var distance: float = port.position.distance_to(settlers.deposit_position)
	var walk_time: float = maxf(distance / balance.settlers_speed, TIME_MARGIN)
	var elapsed: float = balance.harvest_time_at(settlers.level) - settlers.time_left
	var progress: float = minf(minf(elapsed, settlers.time_left) / walk_time, 1.0)
	settlers.position = port.position.lerp(settlers.deposit_position, progress)
	settlers.carried = settlers.trip_goods if settlers.time_left <= walk_time else Goods.NONE


func _deliver(state: Match, settlers: Settlers, port: Port) -> void:
	port.add_goods(settlers.trip_goods)
	settlers.gain_experience(state.balance)
	if Faction.is_merchant(state.players[port.owner_id].faction):
		port.gain_experience(state.balance)
	settlers.trip_goods = Goods.NONE
	settlers.carried = Goods.NONE
	settlers.time_left = 0.0
	settlers.position = port.position
