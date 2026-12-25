class_name HarvestSystem
extends GameSystem
## Les colons vont du port au gisement choisi, ou aux arbres, y récoltent, puis
## rapportent une cargaison. Ils ne partent que si elle aura sa place dans le stock.
## Un port a une unité par niveau et par maison.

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
	var port: Port = state.ports[settlers.port_id]
	var absence: String = absence_of(port, state.players[player_id].faction, order.goods)
	if absence.is_empty() and OpeningSystem.is_needed(port, state.settlers_of(port), order.goods):
		return OpeningSystem.explain(order.goods)
	return absence


## Pourquoi ce port ne donne jamais cette ressource, ou "".
static func absence_of(port: Port, faction: int, goods: int) -> String:
	if goods in port.harvestable:
		return ""
	if not Goods.is_natural(goods):
		return "Cette ressource se fabrique, elle ne se récolte pas"
	if not Goods.can_harvest(faction, goods):
		return "Les pirates ne récoltent pas ce qui s'exporte : ils le volent"
	return "Ce port n'a pas de gisement de cette ressource à portée"


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	state.settlers[order.target_id].change_goods(order.goods)


func tick(state: Match, delta: float) -> void:
	for port: Port in state.ports.values():
		port.await_settlers(delta)
		if state.settlers_of(port).size() + port.settlers_due.size() < port.max_settlers(state.balance):
			state.add_settlers(port)
	for settlers: Settlers in state.settlers.values():
		if settlers.is_fleeing():
			continue
		var port: Port = state.ports[settlers.port_id]
		if not settlers.is_travelling() and not _leave(state, settlers, port):
			if not settlers.is_building():
				settlers.walk_to(port.position, state.balance.settlers_speed * delta)
			continue
		settlers.time_left = maxf(settlers.time_left - delta, 0.0)
		var was_loaded: bool = settlers.carried != Goods.NONE
		settlers.follow_trip(port.position)
		if not was_loaded and settlers.carried == Goods.FURS:
			HuntingSystem.take_animal(state, port)
		_fell_trees(state, settlers)
		if settlers.time_left <= TIME_MARGIN:
			_deliver(state, settlers, port)


func _leave(state: Match, settlers: Settlers, port: Port) -> bool:
	if settlers.goods == Goods.NONE or settlers.is_building():
		return false
	var underway: int = 0
	for other: Settlers in state.settlers_of(port):
		underway += int(other.trip_goods == settlers.goods)
	# Des arbres désignés par le joueur s'abattent même si le stock est plein.
	if not settlers.is_sent and not _has_room(state, port, settlers.goods, underway):
		return false
	settlers.is_sent = false
	if settlers.goods == Goods.WOOD:
		return _leave_for_trees(state, settlers, port)
	if settlers.goods not in port.opened:
		return false
	if settlers.goods == Goods.FURS and not HuntingSystem.has_game(state, port):
		return false
	var deposit: Deposit = state.map.deposit_for(
		port.position, state.balance.harvest_range, settlers.goods
	)
	# Un gisement lointain laisse moins de temps sur place : la durée est la même.
	var walks: float = 2.0 * port.position.distance_to(deposit.position)
	settlers.start_trip(
		[deposit.position], 0.0, port.position, state.balance.settlers_speed,
		state.balance.harvest_time_at(settlers.level)
		/ port.harvest_speed(state.balance, settlers.goods)
		- walks / state.balance.settlers_speed
	)
	return true


func _leave_for_trees(state: Match, settlers: Settlers, port: Port) -> bool:
	settlers.trees = WoodcuttingSystem.choose_trees(state, settlers, port)
	if settlers.trees.is_empty():
		return false
	var works: PackedVector2Array = []
	for tree: int in settlers.trees:
		works.append(state.map.forest().position_of(tree))
	settlers.start_trip(
		works, WoodcuttingSystem.ARM_LENGTH, port.position, state.balance.settlers_speed,
		state.balance.felling_time_at(settlers.level) * settlers.trees.size()
		/ port.harvest_speed(state.balance)
	)
	return true


## Chaque arbre tombe à son tour, puis les colons passent au suivant.
func _fell_trees(state: Match, settlers: Settlers) -> void:
	var fallen: PackedInt32Array = []
	for index: int in settlers.stops_done():
		if index < settlers.trees.size() and not state.felled.has(settlers.trees[index]):
			fallen.append(settlers.trees[index])
	WoodcuttingSystem.fell(state, fallen)


func _has_room(state: Match, port: Port, goods: int, underway: int) -> bool:
	return port.stock_of(goods) + underway < port.stockpile_limit(state.balance)


## Une cargaison attend sa place au port. Le bois en trop est perdu : les colons
## abattaient surtout pour dégager le terrain.
func _deliver(state: Match, settlers: Settlers, port: Port) -> void:
	if _has_room(state, port, settlers.trip_goods, 0):
		port.add_goods(settlers.trip_goods)
	elif settlers.trip_goods != Goods.WOOD:
		return
	settlers.gain_experience(state.balance)
	settlers.end_trip()
	settlers.position = port.position
