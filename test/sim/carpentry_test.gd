extends GdUnitTestSuite
## La charpenterie fine : l'extension française de la scierie. De 0 à cinq niveaux, elle rend plus
## solides tous les bâtiments de sa colonie.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const FIELD: Vector2 = Vector2(0, 45)
const SAWMILL_PLACE: Vector2 = Vector2(-30, 0)
const HUT_PLACE: Vector2 = Vector2(-30, 30)
const PLENTY: int = 999
const CARPENTRY: StringName = FarmExtensionSystem.EXTEND_CARPENTRY

var _balance: Balance
var _simulation: Simulation
var _state: Match


func before_test() -> void:
	_balance = TestBalance.endless_day()
	var map := SeaMap.open_sea()
	map.deposits.append(Deposit.create(Goods.FOOD, FIELD))
	TestMaps.plant(map, SAWMILL_PLACE + Vector2(0, -15), 30)
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(0, 300), Vector2(1000, 300)],
		_balance.target_score, map, [Vector2.ZERO, Vector2(1000, 0)]
	), _balance)
	_state = _simulation._state
	_port().opened = [Goods.FOOD]
	_port().add_building(Building.SAWMILL, SAWMILL_PLACE)
	_port().add_building(Building.FISHING_HUT, HUT_PLACE)
	for goods: int in [Goods.WOOD, Goods.FOOD, Goods.STONE, Goods.RUM, Goods.CLOTH]:
		_port().stockpile[goods] = PLENTY
	_simulation.advance(Simulation.STEP)


func test_a_sawmill_gets_a_carpentry_up_to_level_five_by_paying() -> void:
	for level: int in Balance.MAX_LEVEL:
		assert_int(_level()).is_equal(level)
		var wood: int = _port().stock_of(Goods.WOOD)
		assert_str(_extend_carpentry(SAWMILL_PLACE)).is_empty()
		assert_int(wood - _port().stock_of(Goods.WOOD)).is_equal(
			_balance.extension_cost(level)[Goods.WOOD]
		)
		TestMaps.finish_works(_simulation)
	assert_int(_level()).is_equal(5)
	assert_str(_extend_carpentry(SAWMILL_PLACE)).contains("maximum")
	assert_int(_port().carpentry_level()).is_equal(5)
	assert_array(Array(_port().building_carpentries)).is_equal([5, 0])


func test_the_carpentry_takes_the_time_and_the_place_of_any_extension() -> void:
	var domain: FarmDomain = FarmDomain.of_building(_balance, _state.map, _port(), [], 0)
	var place: Vector2 = domain.usual_place(FarmExtension.CARPENTRY)
	assert_str(domain.refusal_of(
		ExtensionSpot.create(FarmExtension.CARPENTRY, domain.home, place)
	)).is_empty()
	for other: int in [FarmExtension.RESERVE, FarmExtension.WATER_SAW, FarmExtension.NURSERY]:
		var spot: ExtensionSpot = ExtensionSpot.create(other, domain.home, domain.usual_place(other))
		assert_float(place.distance_to(spot.place)).is_greater_equal(
			FarmDomain.RADII[FarmExtension.CARPENTRY] + FarmDomain.RADII[other]
		)
	assert_str(_extend_carpentry(SAWMILL_PLACE)).is_empty()
	var site: Worksite = _state.worksites.values()[-1]
	assert_float(site.work_time).is_equal_approx(_balance.extension_time(0), 0.01)
	assert_str(_extend_carpentry(SAWMILL_PLACE)).contains("en cours")


func test_every_building_of_the_colony_is_sturdier_with_the_level() -> void:
	assert_array(_balance.carpentry_bonus).is_equal([0.05, 0.1, 0.15, 0.2, 0.25])
	var plain: float = _balance.building_solidity(FRENCH_ID, 1)
	assert_float(_port().solidity_of(_balance, 0)).is_equal_approx(plain, 0.001)
	for level: int in range(1, Balance.MAX_LEVEL + 1):
		_port().building_carpentries[0] = level
		for index: int in [0, 1]:
			assert_float(_port().solidity_of(_balance, index)).is_equal_approx(
				_balance.building_solidity(FRENCH_ID, _port().building_levels[index])
				* (1.0 + _balance.carpentry_bonus_at(level)), 0.001
			)


func test_the_bonus_follows_the_real_solidity_of_levels_and_skills() -> void:
	_port().building_levels[1] = 3
	_port().building_carpentries[0] = 4
	assert_float(_port().solidity_of(_balance, 1)).is_equal_approx(
		_balance.building_solidity(FRENCH_ID, 3) * 1.2, 0.001
	)


func test_the_carpentry_does_not_help_another_colony() -> void:
	_port().building_carpentries[0] = 5
	var other: Port = _state.add_port(FRENCH_ID, Vector2(500, 0))
	other.add_building(Building.FISHING_HUT, Vector2(500, 30))
	assert_float(other.solidity_of(_balance, 0)).is_equal_approx(
		_balance.building_solidity(FRENCH_ID, other.building_levels[0]), 0.001
	)


func test_the_best_carpentry_of_the_colony_counts() -> void:
	_port().add_building(Building.SAWMILL, SAWMILL_PLACE + Vector2(0, -60))
	_port().building_carpentries[0] = 2
	_port().building_carpentries[2] = 4
	assert_int(_port().carpentry_level()).is_equal(4)
	assert_float(_port().solidity_of(_balance, 1)).is_equal_approx(
		_balance.building_solidity(FRENCH_ID, _port().building_levels[1]) * 1.2, 0.001
	)


func test_only_a_sawmill_gets_a_carpentry() -> void:
	assert_str(_simulation.submit(
		FRENCH_ID, FarmExtensionSystem.building_order(CARPENTRY, _port().id, HUT_PLACE)
	)).contains("scierie")
	assert_str(_simulation.submit(
		FRENCH_ID, FarmExtensionSystem.farm_order(CARPENTRY, _port().id, Goods.FOOD)
	)).contains("scierie")
	assert_array(Array(_port().building_carpentries)).is_equal([0, 0])


## Prise avec sa colonie, elle sert son nouveau maître, mais seul un Français l'améliore.
func test_only_the_french_build_a_carpentry_but_a_captured_one_still_serves() -> void:
	for faction: int in [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]:
		assert_bool(FarmExtension.is_known_by(faction, FarmExtension.CARPENTRY)).is_equal(
			faction == Faction.FRENCH
		)
	_port().building_carpentries[0] = 3
	_state.transfer_port(_port(), PIRATE_ID)
	assert_str(_simulation.submit(
		PIRATE_ID, FarmExtensionSystem.building_order(CARPENTRY, _port().id, SAWMILL_PLACE)
	)).contains("Seuls les Français")
	assert_int(_port().building_carpentries[0]).is_equal(3)
	assert_float(_port().solidity_of(_balance, 1)).is_equal_approx(
		_balance.building_solidity(PIRATE_ID, _port().building_levels[1]) * 1.15, 0.001
	)


func test_everyone_sees_the_level_and_a_destroyed_sawmill_loses_its_carpentry() -> void:
	_port().building_carpentries[0] = 2
	var seen: Port = Port.from_dict(_port().to_dict(false))
	assert_int(FarmExtension.level_of(seen, FarmExtension.CARPENTRY, Goods.WOOD, 0)).is_equal(2)
	assert_int(FarmExtension.level_of(seen, FarmExtension.CARPENTRY, Goods.FOOD, 1)).is_equal(0)
	assert_int(seen.carpentry_level()).is_equal(2)
	_port().remove_building(0)
	assert_array(Array(_port().building_carpentries)).is_equal([0])
	assert_int(_port().carpentry_level()).is_equal(0)


func _extend_carpentry(place: Vector2) -> String:
	return _simulation.submit(
		FRENCH_ID, FarmExtensionSystem.building_order(CARPENTRY, _port().id, place)
	)


func _level() -> int:
	return FarmExtension.level_of(_port(), FarmExtension.CARPENTRY, Goods.WOOD, 0)


func _port() -> Port:
	return _state.ports.values()[0]
