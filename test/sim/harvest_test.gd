extends GdUnitTestSuite
## Colons : trajets entre le port et les arbres, et visibilité. Les exploitations travaillent
## sans eux : `exploitation_test.gd`.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const FRENCH_PORT: Vector2 = Vector2.ZERO
const PIRATE_PORT: Vector2 = Vector2(1000, 0)
const GOLD_PLACE: Vector2 = Vector2(0, 40)
const FURS_PLACE: Vector2 = Vector2(30, 0)
const WOOD_PLACE: Vector2 = Vector2(0, -50)

var _balance: Balance
var _simulation: Simulation


func before_test() -> void:
	_balance = Balance.new()
	var map := SeaMap.open_sea()
	for port: Vector2 in [FRENCH_PORT, PIRATE_PORT]:
		map.deposits.append(Deposit.create(Goods.GOLD, port + GOLD_PLACE))
		map.deposits.append(Deposit.create(Goods.FURS, port + FURS_PLACE))
		TestMaps.plant(map, port + WOOD_PLACE)
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(0, 20), Vector2(1000, 20)],
		_balance.target_score, map, [FRENCH_PORT, PIRATE_PORT]
	), _balance)
	TestMaps.open_everything(_simulation)
	_port().stockpile.clear()


func test_settlers_fell_the_trees_and_the_wood_arrives_on_their_return() -> void:
	_simulation.advance(5.0)
	assert_bool(_unit().is_outbound).is_true()
	assert_int(_unit().carried).is_equal(Goods.NONE)
	_simulation.advance(WOOD_PLACE.length() / _balance.settlers_speed)
	assert_bool(_unit().is_working).is_true()
	assert_int(_unit().work_goods).is_equal(Goods.WOOD)
	_simulation.advance(_unit().time_left - 5.0)
	assert_int(_unit().carried).is_equal(Goods.WOOD)
	assert_int(_port().stock_of(Goods.WOOD)).is_equal(0)
	_simulation.advance(5.0)
	assert_int(_port().stock_of(Goods.WOOD)).is_equal(1)


func test_settlers_wait_when_the_stock_is_full_then_leave_again() -> void:
	_port().stockpile = {Goods.WOOD: _limit()}
	_simulation.advance(_balance.harvest_time * 2.0)
	assert_int(_port().stock_of(Goods.WOOD)).is_equal(_limit())
	assert_vector(_unit().position).is_equal(FRENCH_PORT)
	_port().take_goods(Goods.WOOD)
	_simulation.advance(_balance.harvest_time)
	assert_int(_port().stock_of(Goods.WOOD)).is_equal(_limit())


func test_two_units_never_overfill_the_stock() -> void:
	_simulation._state.add_settlers(_port())
	_port().stockpile = {Goods.WOOD: _limit() - 1}
	_simulation.advance(1.0)
	var travelling: Array = _simulation.view_for(FRENCH_ID).settlers_of(_port().id).filter(
		func(unit: Settlers) -> bool: return unit.is_travelling()
	)
	assert_array(travelling).has_size(1)


func test_an_enemy_sees_settlers_only_in_sight_and_never_their_orders() -> void:
	_simulation.advance(1.0)
	_simulation.advance(_unit().time_left - 1.0)
	assert_array(_seen_by_pirate()).is_empty()
	_simulation._state.ships[2].position = Vector2(0, 60)
	var seen: Array = _seen_by_pirate()
	assert_array(seen).has_size(1)
	assert_int((seen[0] as Settlers).carried).is_equal(Goods.WOOD)
	assert_int((seen[0] as Settlers).goods).is_equal(Goods.NONE)
	assert_float((seen[0] as Settlers).time_left).is_equal(0.0)
	# Le travail est fini : rien ne dit plus ce qu'ils faisaient.
	assert_int((seen[0] as Settlers).work_goods).is_equal(Goods.NONE)
	var sent: Dictionary = _simulation.view_for(PIRATE_ID).to_dict()
	for data: Dictionary in sent["settlers"]:
		assert_bool(data.has("goods")).is_equal(data["owner_id"] == PIRATE_ID)


func test_each_port_level_brings_a_unit_that_cuts_wood() -> void:
	for level: int in [1, 2, 3]:
		_port().level = level
		_simulation.advance(Simulation.STEP)
		assert_array(_own(FRENCH_ID)).has_size(level)
	for unit: Settlers in _own(FRENCH_ID):
		assert_int(unit.goods).is_equal(Goods.WOOD)


func test_a_founded_port_gets_its_own_settlers() -> void:
	var port: Port = _simulation._state.add_port(FRENCH_ID, Vector2(20, 0))
	assert_array(_simulation.view_for(FRENCH_ID).settlers_of(port.id)).has_size(1)


func test_every_port_of_the_real_map_is_joined_to_its_deposits_by_land() -> void:
	var map: SeaMap = CaribbeanMap.create()
	for port: Vector2 in map.start_ports + map.port_sites:
		var kinds: Array[int] = []
		for deposit: Deposit in map.deposits_within(port, _balance.harvest_range):
			assert_array(kinds).not_contains([deposit.goods])
			kinds.append(deposit.goods)
			for step: int in range(1, 20):
				assert_bool(map.is_land(port.lerp(deposit.position, step / 20.0))).is_true()


func _own(player_id: int) -> Array[Settlers]:
	var view: PlayerView = PlayerView.from_dict(_simulation.view_for(player_id).to_dict())
	return view.settlers_of(view.own_ports()[0].id)


func _unit() -> Settlers:
	return _own(FRENCH_ID)[0]


func _seen_by_pirate() -> Array:
	return PlayerView.from_dict(_simulation.view_for(PIRATE_ID).to_dict()).settlers.values().filter(
		func(unit: Settlers) -> bool: return unit.owner_id == FRENCH_ID
	)


func _port() -> Port:
	return _simulation._state.ports.values()[0]


func _limit() -> int:
	return _balance.stockpile_limit(_port().level)
