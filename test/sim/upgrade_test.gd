extends GdUnitTestSuite
## Amélioration des bâtiments et des ports. Le port français est à l'origine.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const PLENTY: int = 999
const PLACE: Vector2 = Vector2(15, 0)

var _balance: Balance
var _simulation: Simulation


func before_test() -> void:
	_balance = TestBalance.same_ships()
	_balance.ship_vision = 5000.0  # Le brouillard est testé à part.
	_balance.port_cannon_damage = 0.0
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(-600, 0), Vector2(600, 900)],
		1000, SeaMap.open_sea(), [Vector2.ZERO, Vector2(1000, 0)]
	), _balance)
	_state_port(FRENCH_ID).stockpile = {
		Goods.WOOD: PLENTY, Goods.FOOD: PLENTY, Goods.STONE: PLENTY,
		Goods.RUM: PLENTY, Goods.CLOTH: PLENTY,
	}
	_state_port(PIRATE_ID).stockpile = {
		Goods.WOOD: PLENTY, Goods.FOOD: PLENTY, Goods.STONE: PLENTY,
		Goods.RUM: PLENTY, Goods.CLOTH: PLENTY,
	}


func test_each_building_goes_from_level_one_to_five_by_paying() -> void:
	for building: int in _upgradable(Faction.FRENCH):
		var place: Vector2 = Vector2.from_angle(building) * 15.0
		_state_port(FRENCH_ID).add_building(building, place)
		for level: int in range(1, Balance.MAX_LEVEL):
			assert_int(_level(building)).is_equal(level)
			var before: Port = _port(FRENCH_ID)
			assert_str(_upgrade(FRENCH_ID, place)).is_empty()
			var cost: Dictionary[int, int] = _balance.upgrade_cost(building, level)
			for goods: int in Goods.ALL:
				assert_int(before.stock_of(goods) - _port(FRENCH_ID).stock_of(goods)).is_equal(
					cost.get(goods, 0)
				)
			_finish(level)
			assert_int(_level(building)).is_equal(level + 1)
		assert_int(_level(building)).is_equal(5)
		assert_str(_upgrade(FRENCH_ID, place)).contains("maximum")


func test_the_port_itself_goes_to_level_five_and_lodges_more_settlers() -> void:
	for level: int in range(1, Balance.MAX_LEVEL):
		assert_str(_submit(FRENCH_ID, UpgradeSystem.port_order(_unit(FRENCH_ID).id))).is_empty()
		_finish(level)
		_simulation.advance(1.0)
		assert_int(_port(FRENCH_ID).level).is_equal(level + 1)
		assert_int(_view(FRENCH_ID).settlers_of(_port(FRENCH_ID).id).size()).is_equal(level + 1)
	assert_str(
		_submit(FRENCH_ID, UpgradeSystem.port_order(_unit(FRENCH_ID).id))
	).contains("maximum")


func test_each_level_improves_the_effect() -> void:
	var port: Port = _state_port(FRENCH_ID)
	for building: int in _upgradable(Faction.FRENCH):
		port.add_building(building, Vector2.from_angle(building) * 15.0)
	var previous: Array[float] = []
	for level: int in range(1, Balance.MAX_LEVEL + 1):
		port.building_levels.fill(level)
		var seen: Port = _port(FRENCH_ID)
		var effects: Array[float] = [
			seen.stockpile_limit(_balance), -seen.ship_build_time(_balance),
			seen.cannons(_balance), seen.harvest_speed(_balance),
			-seen.refining_time(_balance, Goods.RUM),
		]
		for index: int in previous.size():
			assert_float(effects[index]).is_greater(previous[index])
		previous = effects


func test_a_better_tower_and_a_better_house_really_act() -> void:
	_balance.port_cannon_damage = 5.0
	var port: Port = _state_port(FRENCH_ID)
	port.add_building(Building.TOWER, PLACE)
	port.building_levels[0] = 3
	_simulation._state.ships[2].position = Vector2(0, 40)
	_simulation.advance(Simulation.STEP)
	assert_float(_view(PIRATE_ID).ships[2].hull).is_equal(
		_balance.max_hull - 5.0 * (1 + _balance.tower_cannons[2])
	)
	var times: Array[float] = []
	for level: int in [1, 3]:
		var simulation := Simulation.new(MatchConfig.create(
			[Faction.FRENCH], [Vector2(-600, 0)], 1000,
			TestMaps.open_sea_with([Goods.GOLD], [Vector2.ZERO]), [Vector2.ZERO]
		), _balance)
		var home: Port = simulation._state.ports.values()[0]
		home.add_building(Building.HOUSE, PLACE)
		home.building_levels[0] = level
		simulation.advance(Simulation.STEP)
		times.append((simulation._state.settlers.values()[0] as Settlers).time_left)
	assert_float(times[1]).is_equal_approx(
		times[0] / (1.0 + _balance.house_harvest_speed[2]), 0.1
	)


func test_the_building_keeps_its_effect_during_the_work() -> void:
	_state_port(FRENCH_ID).add_building(Building.WAREHOUSE, PLACE)
	var limit: int = _port(FRENCH_ID).stockpile_limit(_balance)
	_upgrade(FRENCH_ID, PLACE)
	_simulation.advance(_balance.upgrade_time[0] / 2.0)
	assert_bool(_unit(FRENCH_ID).is_building()).is_true()
	assert_bool(_unit(FRENCH_ID).is_working).is_true()
	assert_int(_port(FRENCH_ID).stockpile_limit(_balance)).is_equal(limit)
	_finish(1)
	assert_int(_port(FRENCH_ID).stockpile_limit(_balance)).is_greater(limit)
	assert_bool(_unit(FRENCH_ID).is_building()).is_false()


func test_everyone_sees_the_level_but_not_the_work() -> void:
	_state_port(FRENCH_ID).add_building(Building.TOWER, PLACE)
	_upgrade(FRENCH_ID, PLACE)
	var port_id: int = _port(FRENCH_ID).id
	_simulation._state.ships[2].position = Vector2(0, 80)
	assert_bool(_view(PIRATE_ID).settlers[_unit(FRENCH_ID).id].is_building()).is_false()
	assert_int(_view(PIRATE_ID).ports[port_id].building_level(Building.TOWER)).is_equal(1)
	_finish(1)
	assert_int(_view(PIRATE_ID).ports[port_id].building_level(Building.TOWER)).is_equal(2)


## Ni or, ni fourrures, ni épices : ils ne les ont qu'en volant.
func test_pirates_upgrade_everything_without_stealing() -> void:
	var home: Vector2 = _port(PIRATE_ID).position
	for building: int in _upgradable(Faction.PIRATE):
		_state_port(PIRATE_ID).add_building(building, home + Vector2.from_angle(building) * 15.0)
	for level: int in range(1, Balance.MAX_LEVEL):
		for building: int in _upgradable(Faction.PIRATE):
			for goods: int in _balance.upgrade_cost(building, level):
				assert_bool(Goods.can_obtain(Faction.PIRATE, goods)).is_true()
			var place: Vector2 = home + Vector2.from_angle(building) * 15.0
			var wood: int = _port(PIRATE_ID).stock_of(Goods.WOOD)
			assert_str(_upgrade(PIRATE_ID, place)).is_empty()
			assert_int(_port(PIRATE_ID).stock_of(Goods.WOOD)).is_less(wood)
			_finish(level)
		assert_str(_submit(PIRATE_ID, UpgradeSystem.port_order(_unit(PIRATE_ID).id))).is_empty()
		_finish(level)
	assert_int(_port(PIRATE_ID).level).is_equal(5)
	assert_bool(Array(_port(PIRATE_ID).building_levels).all(
		func(level: int) -> bool: return level == 5
	)).is_true()


## Sinon, un joueur qui n'a qu'un port ne pourrait jamais payer. Sans même un entrepôt.
func test_one_port_can_store_the_price_of_every_level() -> void:
	for level: int in range(1, Balance.MAX_LEVEL):
		for building: int in [Building.NONE] + Building.NAMES.keys():
			var cost: Dictionary[int, int] = _balance.upgrade_cost(building, level)
			assert_int(cost.values().max()).is_less_equal(_balance.stockpile_limit(level))
			assert_bool(cost.has(Goods.WOOD)).is_true()


func test_a_trial_match_divides_the_work_time() -> void:
	var trial: Balance = Balance.trial()
	for step: int in Balance.MAX_LEVEL - 1:
		assert_float(trial.upgrade_time[step]).is_equal_approx(_balance.upgrade_time[step] / 3.0, 0.01)
	for level: int in Balance.MAX_LEVEL:
		assert_float(trial.shipyard_build_time[level]).is_equal_approx(
			_balance.shipyard_build_time[level] / 3.0, 0.01
		)


func test_impossible_upgrades_are_refused() -> void:
	assert_str(_upgrade(FRENCH_ID, PLACE)).contains("pas de bâtiment")
	_state_port(FRENCH_ID).add_building(Building.TOWER, PLACE)
	var second: Settlers = _simulation._state.add_settlers(_state_port(FRENCH_ID))
	assert_str(
		_submit(PIRATE_ID, UpgradeSystem.building_order(second.id, PLACE))
	).contains("pas à vous")
	assert_str(_upgrade(FRENCH_ID, PLACE)).is_empty()
	assert_str(_upgrade(FRENCH_ID, PLACE)).contains("travaillent déjà")
	assert_str(
		_submit(FRENCH_ID, UpgradeSystem.building_order(second.id, PLACE))
	).contains("travaillent déjà")
	_state_port(FRENCH_ID).stockpile.clear()
	assert_str(_submit(FRENCH_ID, UpgradeSystem.port_order(second.id))).contains("bois")


func _submit(player_id: int, order: Order) -> String:
	return _simulation.submit(player_id, order)


func _upgrade(player_id: int, place: Vector2) -> String:
	return _submit(player_id, UpgradeSystem.building_order(_unit(player_id).id, place))


## Marche jusqu'à l'ouvrage comprise.
func _finish(level: int) -> void:
	_simulation.advance(
		_balance.upgrade_time[level - 1] + _balance.building_range * 2.0 / _balance.settlers_speed
	)


func _level(building: int) -> int:
	return _port(FRENCH_ID).building_level(building)


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())


func _port(player_id: int) -> Port:
	return _view(player_id).own_ports()[0]


## Une scierie n'a qu'un niveau.
func _upgradable(faction: int) -> Array[int]:
	return Building.of_faction(faction).filter(
		func(building: int) -> bool: return building != Building.SAWMILL
	)


func _state_port(player_id: int) -> Port:
	return _simulation._state.ports[_port(player_id).id]


func _unit(player_id: int) -> Settlers:
	return _view(player_id).settlers_of(_port(player_id).id)[0]
