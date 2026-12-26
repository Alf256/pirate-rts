extends GdUnitTestSuite
## La route d'un champ finit devant l'ouverture de sa clôture, et ne traverse aucune clôture.

const FRENCH_ID: int = 1

var _balance: Balance


func before_test() -> void:
	_balance = Balance.new()


func test_the_opening_faces_the_port_wherever_it_stands() -> void:
	for turn: int in 12:
		var port: Vector2 = Vector2.from_angle(TAU * turn / 12.0 + 0.1) * 40.0
		var state: Match = _state_with(SeaMap.open_sea(), port, [Goods.FOOD])
		var road: PackedVector2Array = state.ports_of(FRENCH_ID)[0].roads[0]
		var field: Deposit = state.map.deposits[0]
		var opening: Vector2 = _in_field(state.map, field, port, road[-1])
		assert_float(opening.x).is_equal_approx(FarmGate.FIELD_OPENING.x, 0.05)
		assert_float(opening.y).is_equal_approx(FarmGate.FENCE.y + FarmGate.ROOM, 0.05)
		# Le côté ouvert est celui du port.
		var outward: Vector2 = Vector2.DOWN.rotated(state.map.gate_turn(field, port))
		assert_float(outward.dot(port.normalized())).is_greater(0.7)


func test_no_road_of_the_real_map_crosses_a_fence() -> void:
	var map: SeaMap = CaribbeanMap.create()
	var fields: int = 0
	for place: Vector2 in map.all_ports():
		var goods_near: Array[int] = []
		for goods: int in Goods.ALL:
			if map.deposit_for(place, _balance.harvest_range, goods) != null:
				goods_near.append(goods)
		var state: Match = _state_with(map, place, goods_near)
		var port: Port = state.ports_of(FRENCH_ID)[0]
		for goods: int in goods_near:
			var deposit: Deposit = map.deposit_for(place, _balance.harvest_range, goods)
			if deposit.goods not in Forest.FIELDS:
				continue
			fields += 1
			var end: Vector2 = _in_field(map, deposit, place, port.road_to(deposit.position)[-1])
			assert_vector(end).is_equal_approx(
				FarmGate.FIELD_OPENING + Vector2.DOWN * FarmGate.ROOM, Vector2.ONE * 0.05
			)
			for road: PackedVector2Array in port.roads:
				for point: Vector2 in RoadNetwork.spread(road, 0.5):
					var spot: Vector2 = _in_field(map, deposit, place, point).abs()
					assert_bool(spot.x < FarmGate.FENCE.x and spot.y < FarmGate.FENCE.y).is_false()
	assert_int(fields).is_greater(3)


func test_the_farmhouse_leaves_the_opening_free() -> void:
	var map: SeaMap = CaribbeanMap.create()
	for deposit: Deposit in map.deposits:
		if deposit.rock != Vector2.ZERO:
			continue
		for port: Vector2 in map.all_ports():
			if port.distance_to(deposit.position) <= _balance.harvest_range:
				assert_bool(FarmGate.is_in_the_way(
					map, deposit, port, map.farmhouse_place(deposit), _balance.building_radius
				)).is_false()


## Un port seul, avec ces exploitations. Sans carte, un champ est posé au milieu.
func _state_with(map: SeaMap, place: Vector2, opened: Array[int]) -> Match:
	if map.deposits.is_empty():
		map.deposits.append(Deposit.create(Goods.FOOD, Vector2.ZERO))
	var state := Match.new(_balance, 1000, map)
	state.add_player(FRENCH_ID, Faction.FRENCH)
	var port: Port = state.add_port(FRENCH_ID, place)
	port.opened = opened
	RoadSystem.new().tick(state, 0.1)
	return state


## Ce point de la carte, dans le repère du champ.
func _in_field(map: SeaMap, field: Deposit, port: Vector2, point: Vector2) -> Vector2:
	return (point - field.position).rotated(-map.gate_turn(field, port))
