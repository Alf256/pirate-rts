extends GdUnitTestSuite
## La nuit, les charrettes des exploitations dorment au dépôt et repartent à l'aurore.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const FIELD: Vector2 = Vector2(0, 45)

var _balance: Balance
var _simulation: Simulation
var _state: Match


func before_test() -> void:
	_balance = Balance.new()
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
	_simulation.advance(1.0)
	assert_bool(_cart().has_road).is_true()


## Le champ du propriétaire suit sa cargaison ; celui d'un autre ne dit rien.
func test_only_the_owner_knows_how_long_a_load_takes() -> void:
	var cart: FarmCart = _cart()
	assert_float(cart.loading_time).is_greater(0.0)
	assert_float(FarmCart.from_dict(cart.to_dict(true)).loading_time).is_equal(cart.loading_time)
	assert_bool(cart.to_dict(false).has("loading_time")).is_false()


func test_a_cart_at_its_farm_goes_to_the_depot_for_the_night() -> void:
	_state.time = _dusk()
	_simulation.advance(1.0)
	assert_int(_cart().step).is_equal(FarmCart.Step.REST)
	assert_bool(_cart().is_outside()).is_true()
	_simulation.advance(_walk() + 1.0)
	_assert_rests()
	# Toute la nuit.
	_simulation.advance(_night() - _walk() - 3.0)
	_assert_rests()


func test_an_empty_cart_on_the_road_turns_back() -> void:
	_cart().step = FarmCart.Step.BACK
	_cart().walked = 10.0
	_state.time = _dusk()
	_simulation.advance(10.0 / _balance.cart_speed + 0.5)
	_assert_rests()


func test_a_loaded_cart_delivers_first() -> void:
	_cart().step = FarmCart.Step.OUT
	_cart().carried = Goods.FOOD
	_state.time = _dusk()
	_simulation.advance(_walk() + 1.0)
	assert_int(_port().stock_of(Goods.FOOD)).is_equal(1)
	_assert_rests()


func test_a_load_that_finds_no_place_spends_the_night_inside_too() -> void:
	_port().stockpile[Goods.FOOD] = _port().stockpile_limit(_balance)
	_cart().step = FarmCart.Step.OUT
	_cart().carried = Goods.FOOD
	_state.time = _dusk()
	_simulation.advance(_walk() + 1.0)
	assert_int(_cart().carried).is_equal(Goods.FOOD)
	assert_bool(_cart().is_resting).is_true()
	_simulation.advance(_night() - _walk())
	assert_bool(_cart().is_resting).is_false()
	assert_bool(_cart().is_waiting()).is_true()


func test_everything_starts_again_at_dawn_and_nothing_is_lost() -> void:
	_cart().stored = 1
	_simulation.advance(20.0)
	_cart().stored = 1
	_state.time = _dusk()
	_simulation.advance(1.0)
	var left: float = _cart().time_left
	_simulation.advance(_night() - 2.0)
	assert_float(_cart().time_left).is_equal(left)
	assert_int(_cart().stored).is_equal(1)
	_simulation.advance(2.0)
	assert_int(_cart().step).is_equal(FarmCart.Step.BACK)
	assert_bool(_cart().is_outside()).is_true()
	assert_float(_cart().time_left).is_less(left)
	var stock: int = _port().stock_of(Goods.FOOD)
	_simulation.advance(2.0 * _walk() + 2.0)
	assert_int(_port().stock_of(Goods.FOOD)).is_equal(stock + 1)


func test_an_attacked_cart_flees_before_it_goes_to_rest() -> void:
	_cart().step = FarmCart.Step.OUT
	_cart().carried = Goods.FOOD
	_cart().flee(5.0)
	_state.time = _dusk()
	_simulation.advance(2.0)
	assert_int(_cart().carried).is_equal(Goods.FOOD)
	assert_int(_cart().step).is_not_equal(FarmCart.Step.REST)
	_simulation.advance(5.0 + _walk() + 2.0)
	_assert_rests()
	assert_int(_port().stock_of(Goods.FOOD)).is_equal(1)


func test_nobody_sees_nor_hits_a_cart_at_rest() -> void:
	_state.time = _dusk()
	_simulation.advance(_walk() + 2.0)
	_state.add_soldiers(PIRATE_ID, _cart().position + Vector2(0, 3))
	assert_dict(_view(PIRATE_ID).farm_carts).is_empty()
	assert_bool(_view(FRENCH_ID).farm_carts[_cart().id].is_resting).is_true()
	assert_array(LandCombatSystem.foes_of(_state, PIRATE_ID).map(
		func(foe: LandCombatSystem.Foe) -> int: return foe.id
	)).not_contains([_cart().id])


func test_the_carts_of_a_site_work_at_night() -> void:
	_port().stockpile = {Goods.WOOD: 9, Goods.STONE: 9, Goods.FOOD: 9, Goods.GOLD: 9}
	_state.time = _dusk()
	assert_str(_simulation.submit(
		FRENCH_ID, UpgradeSystem.exploitation_order(_port().id, Goods.FOOD)
	)).is_empty()
	_simulation.advance(5.0)
	assert_bool(_state.site_carts.values().any(func(cart: SiteCart) -> bool:
		return cart.is_outside()
	)).is_true()


func _assert_rests() -> void:
	assert_bool(_cart().is_resting).is_true()
	assert_bool(_cart().is_outside()).is_false()
	assert_float(_cart().walked).is_equal(0.0)


func _walk() -> float:
	return RoadSystem.length_of(_cart().road) / _balance.cart_speed


func _dusk() -> float:
	return _balance.day_duration


func _night() -> float:
	return _balance.twilight_duration + _balance.night_duration


func _port() -> Port:
	return _state.ports.values()[0]


func _cart() -> FarmCart:
	return _state.farm_cart_for(_port(), Goods.FOOD)


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())
