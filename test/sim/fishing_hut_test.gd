extends GdUnitTestSuite
## Cabane de pêcheur : une exploitation du rivage, qui nourrit la colonie qui l'a bâtie.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const FIELD: Vector2 = Vector2(45, 0)
const PLACE: Vector2 = Vector2(0, 30)

var _balance: Balance
var _simulation: Simulation
var _state: Match


func before_test() -> void:
	_start(TestBalance.endless_day())


func test_the_port_builds_it_and_its_food_reaches_the_stock_of_this_colony() -> void:
	var other: Port = _state.add_port(FRENCH_ID, Vector2(0, 500))
	_port().stockpile = {Goods.WOOD: 4}
	other.stockpile.clear()
	assert_str(_simulation.submit(
		FRENCH_ID, BuildingSystem.build_order(_port().id, Building.FISHING_HUT, PLACE)
	)).is_empty()
	assert_int(_port().stock_of(Goods.WOOD)).is_equal(4 - _balance.fishing_hut_cost[Goods.WOOD])
	TestMaps.finish_works(_simulation)
	assert_array(_port().buildings).contains_exactly([Building.FISHING_HUT])
	_simulation.advance(1.0)
	assert_int(_cart().goods).is_equal(Goods.FOOD)
	_simulation.advance(_balance.harvest_time)
	assert_int(_port().stock_of(Goods.FOOD)).is_equal(1)
	assert_int(other.stock_of(Goods.FOOD)).is_equal(0)


func test_the_field_and_the_hut_both_work() -> void:
	_add_hut()
	_port().opened.append(Goods.FOOD)
	_simulation.advance(_balance.harvest_time + 2.0)
	var field: FarmCart = _state.farm_cart_for(_port(), Goods.FOOD)
	assert_object(field).is_not_null()
	assert_object(field).is_not_same(_cart())
	assert_int(_port().stock_of(Goods.FOOD)).is_equal(2)


func test_nothing_is_fished_at_night() -> void:
	_start(Balance.new())
	_add_hut()
	while DayCycle.is_work_time(_balance, _state.time):
		_simulation.advance(5.0)
	_port().stockpile.clear()
	_simulation.advance(20.0)
	var left: float = _cart().time_left
	_simulation.advance(10.0)
	assert_bool(DayCycle.is_work_time(_balance, _state.time)).is_false()
	assert_float(_cart().time_left).is_equal(left)


func test_it_works_faster_once_improved() -> void:
	_add_hut()
	_simulation.advance(_balance.harvest_time)
	var slow: float = _cart().loading_time
	assert_float(slow).is_equal_approx(_balance.harvest_time, 0.01)
	_start(TestBalance.endless_day())
	_add_hut()
	_port().stockpile = {Goods.WOOD: 9, Goods.FOOD: 9}
	assert_str(_simulation.submit(
		FRENCH_ID, UpgradeSystem.building_order(_port().id, PLACE)
	)).is_empty()
	TestMaps.finish_works(_simulation)
	assert_int(_port().building_level(Building.FISHING_HUT)).is_equal(2)
	_port().stockpile.clear()
	_simulation.advance(_balance.harvest_time * 2.0)
	assert_float(_cart().loading_time).is_less(slow)


func test_a_captured_hut_feeds_its_new_owner_and_a_destroyed_one_stops() -> void:
	_add_hut()
	_simulation.advance(1.0)
	_state.transfer_port(_port(), PIRATE_ID)
	_simulation.advance(1.0)
	assert_int(_cart().owner_id).is_equal(PIRATE_ID)
	BuildingRepairSystem.damage(_state, _port(), PLACE, 9999.0)
	_simulation.advance(1.0)
	assert_object(_cart()).is_null()
	assert_int(_port().building_level(Building.FISHING_HUT)).is_equal(0)


func test_its_owner_can_have_it_repaired() -> void:
	_add_hut()
	BuildingRepairSystem.damage(_state, _port(), PLACE, 10.0)
	assert_float(_port().building_damage[0]).is_greater(0.0)
	_port().stockpile = {Goods.WOOD: 9, Goods.STONE: 9}
	assert_str(_simulation.submit(
		FRENCH_ID, BuildingRepairSystem.repair_order(_port().id, PLACE)
	)).is_empty()


func _start(balance: Balance) -> void:
	_balance = balance
	var map := SeaMap.open_sea()
	map.deposits.append(Deposit.create(Goods.FOOD, FIELD))
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(0, -160), Vector2(600, -160)],
		_balance.target_score, map, [Vector2.ZERO, Vector2(600, 0)]
	), _balance)
	_state = _simulation._state


func _add_hut() -> void:
	_port().add_building(Building.FISHING_HUT, PLACE)
	_port().stockpile.clear()


func _cart() -> FarmCart:
	return _state.farm_cart_at(PLACE)


func _port() -> Port:
	return _state.ports.values()[0]
