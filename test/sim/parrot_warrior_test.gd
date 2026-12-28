extends GdUnitTestSuite
## Le guerrier perroquet : un homme seul, recruté au village et payé en bonheur. Le joueur 1 est
## indigène, le 2 français. Sans île, on marche partout sauf dans les ports.

const ISLANDER_ID: int = 1
const FRENCH_ID: int = 2
const FRENCH_PORT: Vector2 = Vector2(0, 0)
const CLUB: int = SoldiersWeapon.WAR_CLUB
## Loin de tout port.
const FIELD: Vector2 = Vector2(300, 300)

var _balance: Balance
var _simulation: Simulation
var _state: Match


func before_test() -> void:
	_balance = TestBalance.free_wood()
	_balance.storm_count = 0
	_balance.port_cannon_soldiers_hit = 0.0  # Testé à part.
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.ISLANDER, Faction.FRENCH], [Vector2(600, -300), Vector2(0, -300)],
		1000, SeaMap.open_sea(), [Vector2(600, 0), FRENCH_PORT]
	), _balance)
	_state = _simulation._state


func test_any_village_recruits_him_for_happiness_and_food() -> void:
	var village: Port = _state.ports_of(ISLANDER_ID)[0]
	village.stockpile = {Goods.FOOD: 1}
	village.happiness.points = 4
	assert_str(_recruit()).contains("bonheur")
	village.happiness.points = 5
	assert_str(_recruit()).is_empty()
	assert_int(village.happiness.points).is_equal(0)
	assert_int(village.stock_of(Goods.FOOD)).is_equal(0)
	_simulation.advance(0.1)
	var warrior: Soldiers = _state.soldiers.values()[0]
	assert_int(warrior.count).is_equal(1)
	assert_int(warrior.weapon).is_equal(CLUB)
	assert_bool(_state.land.is_walkable(warrior.position)).is_true()
	assert_str(Soldiers.describe(1, Faction.ISLANDER, CLUB)).is_equal("1 guerrier perroquet")
	assert_str(_simulation.submit(
		ISLANDER_ID, SoldiersSystem.recruit_special_order(village.id)
	)).contains("guerriers")


func test_he_counts_in_the_limit_of_three_units() -> void:
	var village: Port = _state.ports_of(ISLANDER_ID)[0]
	village.stockpile = {Goods.FOOD: 9}
	village.happiness.points = 50
	for index: int in 3:
		assert_str(_recruit()).is_empty()
		_simulation.advance(0.1)
	assert_str(_recruit()).is_equal("3 unités de soldats au maximum")


func test_he_walks_six_units_a_second() -> void:
	var warrior: Soldiers = _add(ISLANDER_ID, FIELD)
	assert_float(_balance.soldiers_speed_of(warrior)).is_equal_approx(6.0, 0.001)
	assert_str(_simulation.submit(
		ISLANDER_ID, SoldiersSystem.move_order(warrior.id, FIELD + Vector2(60, 0))
	)).is_empty()
	_simulation.advance(5.0)
	assert_float(warrior.position.distance_to(FIELD)).is_equal_approx(30.0, 1.0)


## Sur la vraie carte : une pirogue le porte du village à l'île d'en face.
func test_a_village_recruit_crosses_the_sea_in_a_pirogue() -> void:
	var map: SeaMap = CaribbeanMap.create()
	var simulation := Simulation.new(MatchConfig.create(
		[Faction.ISLANDER, Faction.FRENCH], [map.start_positions[0], map.start_positions[1]], 1000,
		map, [map.start_ports[0], map.start_ports[1]]
	), _balance)
	var state: Match = simulation._state
	var village: Port = state.ports_of(ISLANDER_ID)[0]
	village.stockpile = {Goods.FOOD: 1}
	village.happiness.points = 5
	assert_str(simulation.submit(
		ISLANDER_ID, SoldiersSystem.recruit_order(village.id)
	)).is_empty()
	simulation.advance(0.1)
	var warrior: Soldiers = state.soldiers.values()[0]
	var beach: Vector2 = state.land.nearest_walkable(warrior.position, 80.0, true)
	var ship: Ship = state.add_ship(
		ISLANDER_ID, state.navigation.nearest_navigable(beach), 0.0, ShipClass.SMALL
	)
	assert_str(simulation.submit(
		ISLANDER_ID, SoldiersSystem.embark_order(warrior.id, ship.id)
	)).is_empty()
	simulation.advance(30.0)
	assert_int(warrior.ship_id).is_equal(ship.id)
	var target: Port = state.ports_of(FRENCH_ID)[0]
	ship.position = state.navigation.nearest_navigable(target.position)
	assert_str(simulation.submit(
		ISLANDER_ID, SoldiersSystem.land_order([ship.id], target.position)
	)).is_empty()
	simulation.advance(40.0)
	assert_bool(warrior.is_aboard()).is_false()


func test_he_beats_one_soldier_but_loses_to_a_whole_unit() -> void:
	for weapon: int in SoldiersWeapon.of_faction(Faction.FRENCH) + [
		SoldiersWeapon.SWORD, SoldiersWeapon.SABRE, SoldiersWeapon.LONG_RIFLE, SoldiersWeapon.ARQUEBUS,
	]:
		assert_bool(_wins_against(1, weapon)).override_failure_message(
			"Il perd contre un soldat seul : %s" % SoldiersWeapon.NAMES[weapon]
		).is_true()
		assert_bool(_wins_against(6, weapon)).override_failure_message(
			"Il bat une unité complète : %s" % SoldiersWeapon.NAMES[weapon]
		).is_false()


func test_alone_or_two_they_do_not_take_a_port() -> void:
	var port: Port = _state.ports_of(FRENCH_ID)[0]
	for index: int in 2:
		_add(ISLANDER_ID, FRENCH_PORT + Vector2(18, 4 * index))
		_simulation.advance(2.0)
		assert_int(port.capturer_id).is_equal(0)
	_simulation.advance(_balance.port_capture_time * 2.0 + 5.0)
	assert_int(port.owner_id).is_equal(FRENCH_ID)


func test_three_take_a_port_in_twice_the_time() -> void:
	var port: Port = _state.ports_of(FRENCH_ID)[0]
	var warriors: Array[Soldiers] = []
	for index: int in 3:
		warriors.append(_add(ISLANDER_ID, FRENCH_PORT + Vector2(18, 4 * index)))
	_simulation.advance(_balance.port_capture_time + 5.0)
	assert_int(port.capturer_id).is_equal(ISLANDER_ID)
	assert_int(port.owner_id).is_equal(FRENCH_ID)
	# L'un s'en va : tout est à refaire.
	warriors[0].position = FIELD
	_simulation.advance(0.5)
	assert_int(port.capturer_id).is_equal(0)
	warriors[0].position = FRENCH_PORT + Vector2(18, 0)
	_simulation.advance(_balance.port_capture_time * 2.0 - 2.0)
	assert_int(port.owner_id).is_equal(FRENCH_ID)
	_simulation.advance(3.0)
	assert_int(port.owner_id).is_equal(ISLANDER_ID)


func test_ordinary_soldiers_take_a_port_as_before() -> void:
	var village: Port = _state.ports_of(ISLANDER_ID)[0]
	_add(FRENCH_ID, village.position + Vector2(18, 0))
	_simulation.advance(_balance.port_capture_time + 1.0)
	assert_int(village.owner_id).is_equal(FRENCH_ID)


func test_an_enemy_sees_him_only_within_sight() -> void:
	var warrior: Soldiers = _add(ISLANDER_ID, FIELD)
	_simulation.advance(0.1)
	assert_bool(_simulation.view_for(FRENCH_ID).soldiers.has(warrior.id)).is_false()
	_add(FRENCH_ID, FIELD + Vector2(40, 0))
	_simulation.advance(0.1)
	assert_bool(_simulation.view_for(FRENCH_ID).soldiers.has(warrior.id)).is_true()


## Vrai s'il est debout à la fin, face à tant de soldats qui portent cette arme.
func _wins_against(count: int, weapon: int) -> bool:
	_state.soldiers.clear()
	var warrior: Soldiers = _add(ISLANDER_ID, FIELD)
	var foe: Soldiers = _state.add_soldiers(FRENCH_ID, FIELD + Vector2(24, 0), weapon)
	foe.count = count
	assert_str(_simulation.submit(
		ISLANDER_ID, LandCombatSystem.attack_order(warrior.id, foe.position)
	)).is_empty()
	for _second: int in 60:
		_simulation.advance(1.0)
		if _state.soldiers.size() < 2:
			break
	return _state.soldiers.has(warrior.id) and not _state.soldiers.has(foe.id)


func _add(player_id: int, place: Vector2) -> Soldiers:
	return _state.add_soldiers(player_id, place)


func _recruit() -> String:
	return _simulation.submit(
		ISLANDER_ID, SoldiersSystem.recruit_order(_state.ports_of(ISLANDER_ID)[0].id)
	)
