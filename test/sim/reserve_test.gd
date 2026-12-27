extends GdUnitTestSuite
## La réserve d'une exploitation : ses ouvriers préparent la cargaison suivante pendant que
## la charrette est en route.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const FIELD: Vector2 = Vector2(0, 45)

var _balance: Balance
var _simulation: Simulation
var _state: Match


func before_test() -> void:
	_start(TestBalance.endless_day())


func test_the_next_load_is_prepared_while_the_cart_is_on_the_road() -> void:
	while _cart().step == FarmCart.Step.LOAD:
		_simulation.advance(1.0)
	_simulation.advance(1.0)
	assert_bool(_cart().is_outside()).is_true()
	assert_bool(_cart().is_loading).is_true()
	var left: float = _cart().time_left
	_simulation.advance(5.0)
	assert_float(_cart().time_left).is_equal_approx(left - 5.0, 0.2)


func test_a_full_stock_then_a_full_reserve_stop_the_work_and_nothing_is_lost() -> void:
	_port().stockpile[Goods.FOOD] = _limit()
	_simulation.advance(_balance.harvest_time * 5.0)
	assert_array(_balance.reserve_limits).is_equal([1, 2, 3, 4, 5])
	assert_bool(_cart().is_waiting()).is_true()
	assert_int(_cart().carried).is_equal(Goods.FOOD)
	assert_int(_cart().stored).is_equal(2)
	assert_bool(_cart().is_loading).is_false()
	# Une place dans le stock : la charrette livre, puis revient prendre la suivante.
	_port().take_goods(Goods.FOOD)
	var walk: float = RoadSystem.length_of(_cart().road) / _balance.cart_speed
	_simulation.advance(2.0 * walk + 2.0)
	assert_int(_port().stock_of(Goods.FOOD)).is_equal(_limit())
	assert_int(_cart().stored).is_equal(1)
	assert_bool(_cart().is_loading).is_true()
	# Trois cargaisons étaient prêtes : aucune ne se perd ni ne se crée.
	_port().stockpile[Goods.FOOD] = 0
	_simulation.advance(4.0 * walk + 2.0)
	assert_int(_port().stock_of(Goods.FOOD) + _cart().stored + int(_cart().carried != Goods.NONE)).is_equal(2)


func test_without_a_reserve_the_workers_wait_for_the_cart() -> void:
	_port().reserve_levels.clear()
	while _cart().step == FarmCart.Step.LOAD:
		_simulation.advance(1.0)
	while _cart().step != FarmCart.Step.LOAD:
		assert_bool(_cart().is_loading).is_false()
		_simulation.advance(1.0)
	_simulation.advance(1.0)
	assert_bool(_cart().is_loading).is_true()
	assert_int(_cart().stored).is_equal(0)


func test_each_level_keeps_one_more_load() -> void:
	for level: int in range(1, Balance.MAX_LEVEL + 1):
		_port().reserve_levels[Goods.FOOD] = level
		_port().stockpile[Goods.FOOD] = _limit()
		_simulation.advance(_balance.harvest_time * 3.0)
		assert_int(_cart().stored).is_equal(level)


func test_the_pace_stays_the_same_over_many_trips() -> void:
	_simulation.advance(_balance.harvest_time + 1.0)
	assert_int(_port().stock_of(Goods.FOOD)).is_equal(1)
	for load: int in 10:
		_port().stockpile.clear()
		_simulation.advance(_balance.harvest_time)
		assert_int(_port().stock_of(Goods.FOOD)).is_equal(1)
		assert_int(_cart().stored).is_equal(0)


func test_faster_carts_still_save_time() -> void:
	_simulation.advance(_balance.harvest_time)
	assert_float(_cart().loading_time).is_equal_approx(_balance.harvest_time, 0.01)
	_state.players[FRENCH_ID].skills.append(&"good_roads")
	_simulation.advance(_balance.harvest_time)
	assert_float(_cart().loading_time).is_less(_balance.harvest_time - 1.0)


func test_only_the_owner_knows_the_reserve() -> void:
	_port().stockpile[Goods.FOOD] = _limit()
	_simulation.advance(_balance.harvest_time * 5.0)
	_state.add_soldiers(PIRATE_ID, _cart().position + Vector2(45, 0))
	var seen: Dictionary = _simulation.view_for(PIRATE_ID).farm_carts[_cart().id].to_dict(false)
	assert_bool(seen.has("stored") or seen.has("is_loading")).is_false()
	assert_int(_view(PIRATE_ID).farm_carts[_cart().id].stored).is_equal(0)
	assert_int(_view(FRENCH_ID).farm_carts[_cart().id].stored).is_equal(2)


func test_the_reserve_waits_for_the_morning() -> void:
	_start(Balance.new())
	_cart().stored = 1
	_state.time = _balance.day_duration
	var night: float = _balance.twilight_duration + _balance.night_duration
	_simulation.advance(night - 1.0)
	assert_int(_cart().stored).is_equal(1)
	assert_int(_cart().carried).is_equal(Goods.NONE)
	# Elle revient d'abord du dépôt, où elle a dormi.
	_simulation.advance(2.0 + RoadSystem.length_of(_cart().road) / _balance.cart_speed)
	assert_int(_cart().stored).is_equal(0)
	assert_int(_cart().carried).is_equal(Goods.FOOD)


func _start(balance: Balance) -> void:
	_balance = balance
	_balance.storm_count = 0
	_balance.quest_earliest = INF
	var map := SeaMap.open_sea()
	map.islands.clear()
	for port: Vector2 in [Vector2.ZERO, Vector2(600, 0)]:
		map.islands.append(PackedVector2Array([
			port + Vector2(-90, -90), port + Vector2(90, -90), port + Vector2(90, 90),
			port + Vector2(-90, 90),
		]))
	map.deposits.append(Deposit.create(Goods.FOOD, FIELD))
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(0, 200), Vector2(600, 200)], 100000, map,
		[Vector2.ZERO, Vector2(600, 0)]
	), _balance)
	_state = _simulation._state
	_port().stockpile.clear()
	_port().opened = [Goods.FOOD]
	_port().reserve_levels[Goods.FOOD] = 2
	_simulation.advance(Simulation.STEP)


func _limit() -> int:
	return _port().stockpile_limit(_balance)


func _port() -> Port:
	return _state.ports.values()[0]


func _cart() -> FarmCart:
	return _state.farm_cart_for(_port(), Goods.FOOD)


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())
