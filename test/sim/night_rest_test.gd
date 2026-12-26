extends GdUnitTestSuite
## Exploitations et ateliers s'arrêtent du début du crépuscule au début de l'aurore.

const PLACE: Vector2 = Vector2(15, 0)
const FIELD: Vector2 = Vector2(40, 0)

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _port: Port


func before_test() -> void:
	_start(Balance.new())


func test_the_work_stops_at_dusk_and_starts_again_at_dawn() -> void:
	for balance: Balance in [Balance.new(), Balance.trial()]:
		var dusk: float = balance.day_duration
		var dawn: float = dusk + balance.twilight_duration + balance.night_duration
		var day: float = dawn + balance.twilight_duration
		for start: float in [0.0, day]:
			assert_bool(DayCycle.is_work_time(balance, start + 0.1)).is_true()
			assert_bool(DayCycle.is_work_time(balance, start + dusk - 0.1)).is_true()
			assert_bool(DayCycle.is_work_time(balance, start + dusk + 0.1)).is_false()
			assert_bool(DayCycle.is_work_time(balance, start + dawn - 0.1)).is_false()
			assert_bool(DayCycle.is_work_time(balance, start + dawn + 0.1)).is_true()
			assert_float(DayCycle.time_to_work(balance, start + dawn - 5.0)).is_equal_approx(5.0, 0.01)
			assert_float(DayCycle.time_to_work(balance, start + dusk - 5.0)).is_equal(0.0)


func test_a_field_keeps_its_work_for_the_morning() -> void:
	for balance: Balance in [Balance.new(), Balance.trial()]:
		_start(balance)
		_port.opened = [Goods.FOOD]
		_simulation.advance(1.0)
		var cart: FarmCart = _state.farm_cart_for(_port, Goods.FOOD)
		_state.time = _dusk()
		var left: float = cart.time_left
		assert_float(left).is_greater(5.0)
		_simulation.advance(_night() - 1.0)
		assert_float(cart.time_left).is_equal(left)
		assert_int(_port.stock_of(Goods.FOOD)).is_equal(0)
		_simulation.advance(3.0)
		assert_float(cart.time_left).is_between(left - 2.5, left - 1.5)


func test_a_loaded_cart_still_delivers_then_rests() -> void:
	_port.opened = [Goods.FOOD]
	_simulation.advance(1.0)
	var cart: FarmCart = _state.farm_cart_for(_port, Goods.FOOD)
	_balance.cart_speed = 5.0
	cart.time_left = 0.05
	_simulation.advance(0.2)
	assert_int(cart.carried).is_equal(Goods.FOOD)
	_state.time = _dusk()
	_simulation.advance(_night() - 1.0)
	assert_int(_port.stock_of(Goods.FOOD)).is_equal(1)
	assert_int(cart.step).is_equal(FarmCart.Step.LOAD)
	assert_bool(cart.is_loading).is_false()


func test_a_workshop_keeps_its_work_for_the_morning() -> void:
	for building: int in Building.PRODUCTS:
		_start(Balance.new())
		var product: int = Building.PRODUCTS[building]
		_port.add_building(building, PLACE)
		_port.stockpile = _balance.recipe(product, Faction.FRENCH).duplicate()
		_simulation.advance(30.0)
		var left: float = _port.refining[product]
		assert_float(left).is_less(_balance.refining_time[0])
		_state.time = _dusk()
		_simulation.advance(_night() - 1.0)
		assert_float(_port.refining[product]).is_equal(left)
		assert_int(_port.stock_of(product)).is_equal(0)
		_simulation.advance(left + 2.0)
		assert_int(_port.stock_of(product)).is_equal(1)


func test_a_workshop_asks_for_nothing_at_night() -> void:
	_port.add_building(Building.DISTILLERY, PLACE)
	_port.stockpile = {Goods.FOOD: 5}
	_state.time = _dusk()
	_simulation.advance(_night() - 1.0)
	assert_int(_port.stock_of(Goods.FOOD)).is_equal(5)


func test_works_and_ships_go_on_at_night() -> void:
	_port.stockpile = {Goods.WOOD: 9, Goods.STONE: 9, Goods.FOOD: 9}
	var before: int = _state.ships.size()
	assert_str(_simulation.submit(1, ConstructionSystem.build_order(_port.id))).is_empty()
	_state.time = _dusk()
	_simulation.advance(_night() - 1.0)
	assert_int(_state.ships.size()).is_equal(before + 1)


func _start(balance: Balance) -> void:
	_balance = balance
	_balance.storm_count = 0
	_balance.quest_earliest = INF
	_balance.cart_speed = 100.0
	_balance.sawmill_cost = {}
	var map := SeaMap.open_sea()
	map.islands.clear()
	map.islands.append(PackedVector2Array([
		Vector2(-90, -90), Vector2(90, -90), Vector2(90, 90), Vector2(-90, 90),
	]))
	map.deposits.append(Deposit.create(Goods.FOOD, FIELD))
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH], [Vector2(0, 200)], 100000, map, [Vector2.ZERO]
	), _balance)
	_state = _simulation._state
	_port = _state.ports_of(1)[0]
	_port.stockpile.clear()


func _dusk() -> float:
	return _balance.day_duration


## Du début du crépuscule au début de l'aurore.
func _night() -> float:
	return _balance.twilight_duration + _balance.night_duration
