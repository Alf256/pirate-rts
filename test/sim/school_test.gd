extends GdUnitTestSuite
## L'école des mousses : l'extension française de la cabane de pêcheur. De 0 à cinq niveaux, elle
## donne de l'expérience aux navires lancés par sa colonie.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const FIELD: Vector2 = Vector2(0, 45)
const SAWMILL_PLACE: Vector2 = Vector2(-30, 0)
const HUT_PLACE: Vector2 = Vector2(-30, 30)
const PLENTY: int = 999
const SCHOOL: StringName = FarmExtensionSystem.EXTEND_SCHOOL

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
	_state.players[FRENCH_ID].skills.assign([&"school"])
	_simulation.advance(Simulation.STEP)


func test_a_fishing_hut_gets_a_school_up_to_level_five_by_paying() -> void:
	for level: int in Balance.MAX_LEVEL:
		assert_int(_level()).is_equal(level)
		var wood: int = _port().stock_of(Goods.WOOD)
		assert_str(_extend_school(HUT_PLACE)).is_empty()
		assert_int(wood - _port().stock_of(Goods.WOOD)).is_equal(
			_balance.extension_cost(level)[Goods.WOOD]
		)
		TestMaps.finish_works(_simulation)
	assert_int(_level()).is_equal(5)
	assert_str(_extend_school(HUT_PLACE)).contains("maximum")
	assert_int(_port().school_level()).is_equal(5)
	assert_array(Array(_port().building_schools)).is_equal([0, 5])


func test_the_school_takes_the_time_and_the_place_of_any_extension() -> void:
	var domain: FarmDomain = FarmDomain.of_building(_balance, _state.map, _port(), [], 1)
	assert_str(domain.refusal_of(ExtensionSpot.create(
		FarmExtension.SCHOOL, domain.home, domain.usual_place(FarmExtension.SCHOOL)
	))).is_empty()
	assert_vector(domain.usual_place(FarmExtension.SCHOOL)).is_not_equal(
		domain.usual_place(FarmExtension.RESERVE)
	)
	assert_str(_extend_school(HUT_PLACE)).is_empty()
	var site: Worksite = _state.worksites.values()[-1]
	assert_float(site.work_time).is_equal_approx(_balance.extension_time(0), 0.01)
	assert_str(_extend_school(HUT_PLACE)).contains("en cours")


func test_a_ship_launched_here_starts_with_the_experience_of_its_level() -> void:
	assert_array(_balance.school_experience).is_equal([1, 1, 2, 2, 3])
	assert_int(_launch().experience).is_equal(0)
	for level: int in range(1, Balance.MAX_LEVEL + 1):
		_port().building_schools[1] = level
		var ship: Ship = _launch()
		assert_int(ship.experience).is_equal(_balance.school_experience_at(level))
		assert_int(ship.level).is_equal(Balance.level_for(
			ship.experience, _balance.level_experience_of(ship)
		))


func test_the_school_does_not_help_another_colony_nor_other_ships() -> void:
	_port().building_schools[1] = 5
	var other: Port = _state.add_port(FRENCH_ID, Vector2(500, 0))
	assert_int(LaunchSystem.launch(_state, other, ShipClass.SMALL).experience).is_equal(0)
	assert_int(_state.add_ship(FRENCH_ID, Vector2(0, 100)).experience).is_equal(0)
	assert_int(
		_state.add_ship(FRENCH_ID, Vector2(0, 100), 0.0, ShipClass.FISHING_BOAT).experience
	).is_equal(0)


func test_the_best_school_of_the_colony_counts() -> void:
	_port().add_building(Building.FISHING_HUT, HUT_PLACE + Vector2(0, 40))
	_port().building_schools[1] = 2
	_port().building_schools[2] = 4
	assert_int(_launch().experience).is_equal(2)


func test_a_school_needs_its_skill_even_to_grow() -> void:
	_state.players[FRENCH_ID].skills.clear()
	assert_str(_extend_school(HUT_PLACE)).contains("École des mousses")
	_port().building_schools[1] = 3
	assert_str(_extend_school(HUT_PLACE)).contains("École des mousses")
	assert_int(_launch().experience).is_equal(2)


func test_only_a_fishing_hut_gets_a_school() -> void:
	assert_str(_simulation.submit(
		FRENCH_ID, FarmExtensionSystem.building_order(SCHOOL, _port().id, SAWMILL_PLACE)
	)).contains("cabane de pêcheur")
	assert_str(_simulation.submit(
		FRENCH_ID, FarmExtensionSystem.farm_order(SCHOOL, _port().id, Goods.FOOD)
	)).contains("cabane de pêcheur")
	assert_array(Array(_port().building_schools)).is_equal([0, 0])


## Prise avec sa colonie, elle sert son nouveau maître, mais seul un Français l'améliore.
func test_only_the_french_build_a_school_but_a_captured_one_still_serves() -> void:
	for faction: int in [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]:
		assert_bool(FarmExtension.is_known_by(faction, FarmExtension.SCHOOL)).is_equal(
			faction == Faction.FRENCH
		)
	_port().building_schools[1] = 3
	_state.transfer_port(_port(), PIRATE_ID)
	assert_str(_simulation.submit(
		PIRATE_ID, FarmExtensionSystem.building_order(SCHOOL, _port().id, HUT_PLACE)
	)).contains("Seuls les Français")
	assert_int(_port().building_schools[1]).is_equal(3)
	assert_int(LaunchSystem.launch(_state, _port(), ShipClass.SMALL).experience).is_equal(2)


func test_everyone_sees_the_level_and_a_destroyed_hut_loses_its_school() -> void:
	_port().building_schools[1] = 4
	var seen: Port = Port.from_dict(_port().to_dict(false))
	assert_int(FarmExtension.level_of(seen, FarmExtension.SCHOOL, Goods.FOOD, 1)).is_equal(4)
	assert_int(seen.school_level()).is_equal(4)
	assert_int(FarmExtension.level_of(seen, FarmExtension.SCHOOL, Goods.WOOD, 0)).is_equal(0)
	_port().remove_building(0)
	assert_array(Array(_port().building_schools)).is_equal([4])
	_port().remove_building(0)
	assert_int(_port().school_level()).is_equal(0)


func _extend_school(place: Vector2) -> String:
	return _simulation.submit(
		FRENCH_ID, FarmExtensionSystem.building_order(SCHOOL, _port().id, place)
	)


func _level() -> int:
	return FarmExtension.level_of(_port(), FarmExtension.SCHOOL, Goods.FOOD, 1)


func _launch() -> Ship:
	return LaunchSystem.launch(_state, _port(), ShipClass.SMALL)


func _port() -> Port:
	return _state.ports.values()[0]
