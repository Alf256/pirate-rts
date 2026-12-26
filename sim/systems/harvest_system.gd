class_name HarvestSystem
extends GameSystem
## Les colons vont du port aux arbres, les abattent, puis rapportent une cargaison de
## bois. Ils ne partent que si elle aura sa place dans le stock. Un port a une unité par
## niveau et par maison. Les exploitations travaillent sans eux : `ExploitationSystem`.

## Absorbe les arrondis du compte à rebours.
const TIME_MARGIN: float = 0.001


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
		settlers.follow_trip(port.position)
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
	return _leave_for_trees(state, settlers, port)


func _leave_for_trees(state: Match, settlers: Settlers, port: Port) -> bool:
	settlers.trees = WoodcuttingSystem.choose_trees(state, settlers, port)
	if settlers.trees.is_empty():
		return false
	var works: PackedVector2Array = []
	for tree: int in settlers.trees:
		works.append(state.map.forest().position_of(tree))
	settlers.start_trip(
		works, WoodcuttingSystem.ARM_LENGTH, port.position, state.balance.settlers_speed,
		state.balance.felling_time * settlers.trees.size()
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


## Le bois en trop est perdu : les colons abattaient surtout pour dégager le terrain.
func _deliver(state: Match, settlers: Settlers, port: Port) -> void:
	if _has_room(state, port, settlers.trip_goods, 0):
		port.add_goods(settlers.trip_goods)
	settlers.end_trip()
	settlers.position = port.position
