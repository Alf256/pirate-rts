extends GdUnitTestSuite
## Les coureurs des bois : l'extension française du camp de trappeurs. De 0 à cinq niveaux, ils
## travaillent la nuit, de plus en plus vite. Leur guérite, au niveau 4, tire sur les soldats.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const GAME: Vector2 = Vector2(45, 0)
const QUARRY: Vector2 = Vector2(0, 45)
const PLENTY: int = 999
const RUNNERS: StringName = FarmExtensionSystem.EXTEND_RUNNERS

var _balance: Balance
var _simulation: Simulation
var _state: Match


func before_test() -> void:
	_balance = Balance.new()
	var map := SeaMap.open_sea()
	map.deposits.append(Deposit.create(Goods.STONE, QUARRY))
	map.deposits.append(Deposit.create(Goods.FURS, GAME))
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(0, 300), Vector2(1000, 300)],
		_balance.target_score, map, [Vector2.ZERO, Vector2(1000, 0)]
	), _balance)
	_state = _simulation._state
	_port().opened = [Goods.STONE, Goods.FURS]
	for goods: int in [Goods.WOOD, Goods.FOOD, Goods.STONE, Goods.RUM, Goods.CLOTH]:
		_port().stockpile[goods] = PLENTY
	_simulation.advance(Simulation.STEP)


func test_a_camp_gets_runners_up_to_level_five_by_paying() -> void:
	for level: int in Balance.MAX_LEVEL:
		assert_int(_port().runners_level).is_equal(level)
		var wood: int = _port().stock_of(Goods.WOOD)
		assert_str(_extend(Goods.FURS)).is_empty()
		assert_int(wood - _port().stock_of(Goods.WOOD)).is_equal(
			_balance.extension_cost(level)[Goods.WOOD]
		)
		TestMaps.finish_works(_simulation)
	assert_int(_port().runners_level).is_equal(5)
	assert_str(_extend(Goods.FURS)).contains("maximum")
	assert_int(Port.from_dict(_port().to_dict(false)).runners_level).is_equal(5)


func test_each_level_adds_a_fifth_of_the_speed_at_night() -> void:
	for level: int in Balance.MAX_LEVEL + 1:
		_port().runners_level = level
		assert_float(_work_done(Goods.FURS, _midnight())).is_equal_approx(level * 0.2 * 10.0, 0.2)
		assert_float(_work_done(Goods.STONE, _midnight())).is_equal(0.0)


func test_the_day_does_not_change() -> void:
	for level: int in [0, 5]:
		_port().runners_level = level
		assert_float(_work_done(Goods.FURS, 1.0)).is_equal_approx(10.0, 0.2)


func test_the_cart_also_works_at_night() -> void:
	_port().runners_level = 5
	_port().stockpile[Goods.FURS] = 0
	_state.time = _midnight()
	var cart: FarmCart = _state.farm_cart_for(_port(), Goods.FURS)
	cart.is_loading = true
	cart.loading_time = 100.0
	cart.time_left = 1.0
	_simulation.advance(30.0)
	assert_bool(DayCycle.is_work_time(_balance, _state.time)).is_false()
	assert_int(_port().stock_of(Goods.FURS)).is_equal(1)


func test_only_the_french_have_them_and_only_at_a_camp() -> void:
	assert_str(_extend(Goods.STONE)).is_equal(FarmExtensionSystem.MISPLACED[FarmExtension.RUNNERS])
	_state.players[FRENCH_ID].faction = Faction.SPANISH
	assert_str(_extend(Goods.FURS)).is_equal(FarmExtensionSystem.FOREIGN[FarmExtension.RUNNERS])


## Pris avec sa colonie, le camp garde ses coureurs des bois.
func test_a_captured_camp_still_works_at_night() -> void:
	_port().runners_level = 5
	_port().owner_id = PIRATE_ID
	_simulation.advance(Simulation.STEP)
	assert_float(_work_done(Goods.FURS, _midnight())).is_equal_approx(10.0, 0.2)


func test_the_tower_shoots_like_a_single_musketeer_from_level_four() -> void:
	_port().runners_level = 3
	var enemies: Soldiers = _land(PIRATE_ID, 15.0)
	_simulation.advance(_balance.watchtower_reload_time * 5.5)
	assert_int(enemies.count).is_equal(6)
	_port().runners_level = 4
	_simulation.advance(_balance.watchtower_reload_time * 4.5)
	assert_int(enemies.count).is_equal(5)


func test_the_tower_spares_friends_and_whoever_is_far_or_at_sea() -> void:
	_port().runners_level = 5
	var friends: Soldiers = _land(FRENCH_ID, -15.0)
	var far: Soldiers = _land(PIRATE_ID, _balance.watchtower_range + 2.0)
	var aboard: Soldiers = _land(PIRATE_ID, 15.0)
	aboard.ship_id = _state.ships.values()[0].id
	_simulation.advance(_balance.watchtower_reload_time * 10.0)
	for unit: Soldiers in [friends, far, aboard]:
		assert_int(unit.count).is_equal(6)
		assert_float(unit.wounds).is_equal(0.0)


func _land(player_id: int, distance: float) -> Soldiers:
	var domain := FarmDomain.of_farm(
		_balance, _state.map, _port(), [], _state.map.deposits[1]
	)
	domain.settle(FarmExtension.RUNNERS)
	var tower: Vector2 = domain.spot_of(FarmExtension.RUNNERS).place
	return _state.add_soldiers(player_id, tower + Vector2(distance, 0))


func _midnight() -> float:
	return _balance.day_duration + _balance.twilight_duration + 5.0


## Travail fait en dix secondes à partir de cette heure.
func _work_done(goods: int, time: float) -> float:
	_state.time = time
	var cart: FarmCart = _state.farm_cart_for(_port(), goods)
	cart.is_loading = true
	cart.loading_time = 200.0
	cart.time_left = 200.0
	_simulation.advance(10.0)
	return 200.0 - cart.time_left


func _extend(goods: int) -> String:
	return _simulation.submit(
		FRENCH_ID, FarmExtensionSystem.farm_order(RUNNERS, _port().id, goods)
	)


func _port() -> Port:
	return _state.ports.values()[0]
