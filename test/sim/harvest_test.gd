extends GdUnitTestSuite
## Colons : trajets entre le port et les gisements, choix du joueur et visibilité.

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


func test_settlers_walk_to_the_deposit_and_the_goods_arrive_on_their_return() -> void:
	var walk: float = GOLD_PLACE.length() / _balance.settlers_speed
	_simulation.advance(walk / 2.0)
	assert_vector(_unit().position).is_equal_approx(GOLD_PLACE / 2.0, Vector2.ONE * 0.2)
	assert_int(_unit().carried).is_equal(Goods.NONE)
	_simulation.advance(walk)
	assert_vector(_unit().position).is_equal(GOLD_PLACE)
	_simulation.advance(_balance.harvest_time - walk * 2.0)
	assert_vector(_unit().position).is_equal_approx(GOLD_PLACE / 2.0, Vector2.ONE * 0.2)
	assert_int(_unit().carried).is_equal(Goods.GOLD)
	assert_int(_port().stock_of(Goods.GOLD)).is_equal(0)
	_simulation.advance(walk / 2.0)
	assert_int(_port().stock_of(Goods.GOLD)).is_equal(1)


func test_every_deposit_takes_the_same_time() -> void:
	for goods: int in [Goods.FURS, Goods.GOLD]:
		_assign(FRENCH_ID, goods)
		_port().stockpile.clear()
		_simulation.advance(_balance.harvest_time)
		assert_int(_port().stock_of(goods)).is_equal(1)


func test_changing_deposit_once_there_finishes_the_trip_and_loses_nothing() -> void:
	_simulation.advance(GOLD_PLACE.length() / _balance.settlers_speed + 10.0)
	assert_str(_assign(FRENCH_ID, Goods.WOOD)).is_empty()
	assert_int(_unit().trip_goods).is_equal(Goods.GOLD)
	_simulation.advance(_unit().time_left)
	assert_int(_port().stock_of(Goods.GOLD)).is_equal(1)
	_simulation.advance(_balance.harvest_time)
	assert_int(_port().stock_of(Goods.WOOD)).is_equal(1)
	assert_int(_port().stock_of(Goods.GOLD)).is_equal(1)


## Rien n'est encore récolté : ils changent de route sans repasser par le port.
func test_what_they_are_seen_doing_follows_the_work_and_not_the_last_order() -> void:
	_simulation.advance(GOLD_PLACE.length() / _balance.settlers_speed + 10.0)
	_assign(FRENCH_ID, Goods.WOOD)
	assert_int(_unit().goods).is_equal(Goods.WOOD)
	assert_bool(_unit().is_working).is_true()
	assert_int(_unit().work_goods).is_equal(Goods.GOLD)
	_simulation.advance(_unit().time_left + 1.0)
	_simulation.advance((WOOD_PLACE.length() / _balance.settlers_speed) + 5.0)
	assert_bool(_unit().is_working).is_true()
	assert_int(_unit().work_goods).is_equal(Goods.WOOD)


func test_settlers_still_on_their_way_follow_a_new_order_at_once() -> void:
	_simulation.advance(10.0)
	var turn: Vector2 = _unit().position
	_assign(FRENCH_ID, Goods.FURS)
	_simulation.advance(1.0)
	assert_int(_unit().trip_goods).is_equal(Goods.FURS)
	assert_vector(_unit().position).is_equal_approx(
		turn.move_toward(FURS_PLACE, _balance.settlers_speed), Vector2.ONE * 0.1
	)
	_simulation.advance(_unit().time_left + 1.0)
	assert_int(_port().stock_of(Goods.FURS)).is_equal(1)
	assert_int(_port().stock_of(Goods.GOLD)).is_equal(0)


func test_settlers_wait_when_the_stock_is_full_then_leave_again() -> void:
	_port().stockpile = {Goods.GOLD: _limit()}
	_simulation.advance(_balance.harvest_time * 2.0)
	assert_int(_port().stock_of(Goods.GOLD)).is_equal(_limit())
	assert_vector(_unit().position).is_equal(FRENCH_PORT)
	_port().take_goods(Goods.GOLD)
	_simulation.advance(_balance.harvest_time)
	assert_int(_port().stock_of(Goods.GOLD)).is_equal(_limit())


func test_waiting_settlers_can_be_sent_elsewhere_at_once() -> void:
	_port().stockpile = {Goods.GOLD: _limit()}
	_simulation.advance(1.0)
	_assign(FRENCH_ID, Goods.FURS)
	_simulation.advance(_balance.harvest_time)
	assert_int(_port().stock_of(Goods.FURS)).is_equal(1)


## Le stock a pu se remplir autrement pendant le trajet.
func test_a_cargo_that_finds_the_stock_full_waits_for_its_place() -> void:
	_simulation.advance(10.0)
	_port().stockpile = {Goods.GOLD: _limit()}
	_simulation.advance(_balance.harvest_time)
	assert_int(_unit().carried).is_equal(Goods.GOLD)
	assert_int(_port().stock_of(Goods.GOLD)).is_equal(_limit())
	_port().take_goods(Goods.GOLD)
	_simulation.advance(Simulation.STEP)
	assert_int(_port().stock_of(Goods.GOLD)).is_equal(_limit())
	assert_int(_unit().carried).is_equal(Goods.NONE)


func test_two_units_never_overfill_the_stock() -> void:
	_simulation._state.add_settlers(_port())
	for unit: Settlers in _simulation._state.settlers.values():
		unit.goods = _port().harvestable[0]
	_port().stockpile = {Goods.GOLD: _limit() - 1}
	_simulation.advance(1.0)
	var travelling: Array = _simulation.view_for(FRENCH_ID).settlers_of(_port().id).filter(
		func(unit: Settlers) -> bool: return unit.is_travelling()
	)
	assert_array(travelling).has_size(1)


func test_pirates_harvest_everything_but_what_can_be_exported() -> void:
	var map := SeaMap.open_sea()
	for goods: int in Goods.NATURAL:
		if goods != Goods.WOOD:
			map.deposits.append(Deposit.create(goods, Vector2(30, 0)))
	var simulation := Simulation.new(
		MatchConfig.create([Faction.PIRATE], [Vector2(0, 40)], 1000, map, [Vector2.ZERO]), _balance
	)
	TestMaps.open_everything(simulation)
	var port: Port = simulation.view_for(1).own_ports()[0]
	assert_array(port.harvestable).contains_exactly([Goods.FOOD, Goods.STONE])
	for goods: int in [Goods.STONE, Goods.FOOD]:
		var unit: Settlers = simulation.view_for(1).settlers_of(port.id)[0]
		assert_str(simulation.submit(1, HarvestSystem.assign_order(unit.id, goods))).is_empty()
		simulation.advance(_balance.harvest_time * 2.0)
		assert_int(simulation.view_for(1).own_ports()[0].stock_of(goods)).is_greater(0)


func test_pirates_start_with_wood() -> void:
	var unit: Settlers = _own(PIRATE_ID)[0]
	assert_int(unit.goods).is_equal(Goods.WOOD)
	assert_str(_assign(PIRATE_ID, Goods.GOLD)).contains("volent")
	_simulation.advance(_balance.harvest_time)
	var port: Port = _simulation.view_for(PIRATE_ID).own_ports()[0]
	assert_int(port.stock_of(Goods.WOOD)).is_equal(_balance.starting_wood + 1)


func test_invalid_assignments_are_refused() -> void:
	assert_str(_assign(FRENCH_ID, Goods.SPICES)).contains("portée")
	assert_str(_assign(FRENCH_ID, Goods.RUM)).contains("se fabrique")
	assert_str(_assign(FRENCH_ID, Goods.NONE)).is_not_empty()
	assert_str(_assign(FRENCH_ID, 99)).is_not_empty()
	var enemy_unit: int = _own(PIRATE_ID)[0].id
	for id: int in [enemy_unit, 9999, _port().id]:
		var order: Order = HarvestSystem.assign_order(id, Goods.WOOD)
		assert_str(_simulation.submit(FRENCH_ID, order)).is_equal("Ces colons ne sont pas à vous")


func test_an_enemy_sees_settlers_only_in_sight_and_never_their_orders() -> void:
	_simulation.advance(_balance.harvest_time - 1.0)
	assert_array(_seen_by_pirate()).is_empty()
	_simulation._state.ships[2].position = Vector2(0, 60)
	var seen: Array = _seen_by_pirate()
	assert_array(seen).has_size(1)
	assert_int((seen[0] as Settlers).carried).is_equal(Goods.GOLD)
	assert_int((seen[0] as Settlers).goods).is_equal(Goods.NONE)
	assert_float((seen[0] as Settlers).time_left).is_equal(0.0)
	# Le travail est fini : rien ne dit plus ce qu'ils faisaient.
	assert_int((seen[0] as Settlers).work_goods).is_equal(Goods.NONE)
	var sent: Dictionary = _simulation.view_for(PIRATE_ID).to_dict()
	for data: Dictionary in sent["settlers"]:
		assert_bool(data.has("goods")).is_equal(data["owner_id"] == PIRATE_ID)


func test_each_port_level_brings_a_unit_on_another_deposit() -> void:
	for level: int in [1, 2, 3]:
		_port().level = level
		_simulation.advance(Simulation.STEP)
		assert_array(_own(FRENCH_ID)).has_size(level)
	var chosen: Array = _own(FRENCH_ID).map(func(unit: Settlers) -> int: return unit.goods)
	assert_array(chosen).contains_exactly_in_any_order([Goods.GOLD, Goods.FURS, Goods.WOOD])


func test_experienced_settlers_harvest_faster_whatever_the_goods() -> void:
	var previous: float = INF
	for level: int in [1, 2, 3]:
		_reach_level(level)
		for goods: int in [Goods.GOLD, Goods.FURS]:
			var time: float = _trip_time(goods)
			assert_float(time).is_equal_approx(_balance.harvest_time_at(level), 0.1)
			assert_float(time).is_less(previous)
		previous = _balance.harvest_time_at(level)
	assert_float(_balance.harvest_time_at(1)).is_equal(_balance.harvest_time)


func test_each_cargo_gives_experience_and_changing_deposit_keeps_it() -> void:
	var enough: int = _balance.settlers_level_experience[0]
	for index: int in enough:
		assert_int(_unit().level).is_equal(1)
		assert_int(_unit().experience).is_equal(index)
		_assign(FRENCH_ID, [Goods.GOLD, Goods.FURS, Goods.WOOD][index % 3] as int)
		_simulation.advance(_balance.harvest_time)
	assert_int(_unit().experience).is_equal(enough)
	assert_int(_unit().level).is_equal(2)


func test_pirate_settlers_learn_too_and_an_enemy_does_not_see_it() -> void:
	_simulation.advance(_balance.harvest_time)
	assert_int(_own(PIRATE_ID)[0].experience).is_equal(1)
	_simulation._state.ships[2].position = Vector2(0, 60)
	var seen: Settlers = _seen_by_pirate()[0]
	assert_int(seen.experience).is_equal(0)
	assert_int(seen.level).is_equal(1)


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


func _assign(player_id: int, goods: int) -> String:
	# Comme par le réseau.
	var data: Dictionary = HarvestSystem.assign_order(_own(player_id)[0].id, goods).to_dict()
	return _simulation.submit(player_id, Order.from_dict(data))


func _reach_level(level: int) -> void:
	var unit: Settlers = _simulation._state.settlers_of(_port())[0]
	while unit.level < level:
		unit.gain_experience(_balance)


## Durée d'un trajet complet, sans laisser l'unité changer de niveau.
func _trip_time(goods: int) -> float:
	var unit: Settlers = _simulation._state.settlers_of(_port())[0]
	unit.end_trip()
	unit.position = _port().position
	unit.goods = goods
	_port().stockpile.clear()
	var start: float = _simulation.view_for(FRENCH_ID).time
	var experience: int = unit.experience
	while unit.experience == experience and _simulation.view_for(FRENCH_ID).time < start + 1000.0:
		_simulation.advance(Simulation.STEP)
	unit.experience = experience
	unit.level = Balance.level_for(experience, _balance.settlers_level_experience)
	return _simulation.view_for(FRENCH_ID).time - start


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
