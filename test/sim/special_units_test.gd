extends GdUnitTestSuite
## Canonniers, piquiers et artificiers. Le joueur 1 est français, le 2 pirate, le 3
## espagnol. Sans île, on marche partout sauf dans les ports et les bâtiments.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const SPANISH_ID: int = 3
const FRENCH_PORT: Vector2 = Vector2(0, 0)
const FIELD: Vector2 = Vector2(300, 300)
const LONGEST_FIGHT: float = 120.0

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _port: Port


func before_test() -> void:
	_balance = TestBalance.free_wood()
	_balance.storm_count = 0
	_balance.port_cannon_damage = 0.0
	_balance.port_cannon_soldiers_hit = 0.0
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE, Faction.SPANISH],
		[Vector2(0, -300), Vector2(600, -300), Vector2(-600, -300)],
		1000, SeaMap.open_sea(), [FRENCH_PORT, Vector2(600, 0), Vector2(-600, 0)]
	), _balance)
	_state = _simulation._state
	_port = _state.ports_of(FRENCH_ID)[0]
	TestMaps.add_barracks(_state)


func test_a_level_two_barracks_also_recruits_the_special_unit() -> void:
	var names: Array[String] = []
	for player: Player in _state.players.values():
		var port: Port = _state.ports_of(player.id)[0]
		port.stockpile = {}
		var order: Order = SoldiersSystem.recruit_special_order(port.id)
		assert_str(_simulation.submit(player.id, order)).contains("niveau 2")
		port.building_levels[0] = 2
		assert_str(_simulation.submit(player.id, order)).contains("Il manque")
		var weapon: int = SoldiersWeapon.special_of(player.faction)
		for goods: int in _balance.special_unit_costs[weapon]:
			assert_bool(Goods.can_obtain(player.faction, goods)).is_true()
			port.stockpile[goods] = _balance.special_unit_costs[weapon][goods]
		assert_str(_simulation.submit(player.id, order)).is_empty()
		var unit: Soldiers = _view(player.id).soldiers.values()[0]
		assert_int(unit.weapon).is_equal(weapon)
		names.append(Soldiers.describe(unit.count, player.faction, unit.weapon))
	assert_array(names).is_equal(["4 canonniers", "4 artificiers", "6 piquiers"])


func test_three_units_at_most_of_all_kinds() -> void:
	for weapon: int in [-1, SoldiersWeapon.CANNON, SoldiersWeapon.CANNON]:
		_state.add_soldiers(FRENCH_ID, FIELD, weapon)
	_port.building_levels[0] = 2
	_port.stockpile = {Goods.FOOD: 9, Goods.STONE: 9, Goods.GUNPOWDER: 9}
	for order: Order in [
		SoldiersSystem.recruit_order(_port.id), SoldiersSystem.recruit_special_order(_port.id),
	]:
		assert_str(_simulation.submit(FRENCH_ID, order)).contains("3 unités")


func test_a_special_unit_keeps_its_weapon_and_refills_to_its_own_size() -> void:
	var unit: Soldiers = _state.add_soldiers(FRENCH_ID, Vector2(20, 0), SoldiersWeapon.CANNON)
	_port.stockpile = {Goods.FOOD: 9, Goods.WOOD: 9, Goods.GUNPOWDER: 9}
	assert_str(_simulation.submit(
		FRENCH_ID, WeaponSystem.equip_order(unit.id, SoldiersWeapon.MUSKET)
	)).contains("garde son arme")
	assert_str(_simulation.submit(
		FRENCH_ID, LandCombatSystem.refill_order(unit.id)
	)).contains("complet")
	unit.count = 2
	assert_str(_simulation.submit(FRENCH_ID, LandCombatSystem.refill_order(unit.id))).is_empty()
	_simulation.advance(_balance.soldiers_refill_time * 4.0)
	assert_int(unit.count).is_equal(4)


func test_each_unit_beats_one_and_loses_to_another() -> void:
	# Le premier gagne. Chacun part à l'attaque de l'autre, à 45 unités.
	for pair: Array in [
		[SPANISH_ID, SoldiersWeapon.PIKE, PIRATE_ID, SoldiersWeapon.SABRE],
		[FRENCH_ID, SoldiersWeapon.MUSKET, SPANISH_ID, SoldiersWeapon.PIKE],
		[FRENCH_ID, SoldiersWeapon.CANNON, PIRATE_ID, SoldiersWeapon.LONG_RIFLE],
		[PIRATE_ID, SoldiersWeapon.SABRE, FRENCH_ID, SoldiersWeapon.CANNON],
		[PIRATE_ID, SoldiersWeapon.POWDER_BARREL, FRENCH_ID, SoldiersWeapon.CANNON],
		[SPANISH_ID, SoldiersWeapon.SWORD, PIRATE_ID, SoldiersWeapon.POWDER_BARREL],
	]:
		_state.soldiers.clear()
		# En plein jour : la nuit, ils ne se verraient pas à cette distance.
		_state.time = 0.0
		var winner: Soldiers = _state.add_soldiers(pair[0] as int, FIELD, pair[1] as int)
		var loser: Soldiers = _state.add_soldiers(
			pair[2] as int, FIELD + Vector2(45, 0), pair[3] as int
		)
		_attack(winner, loser.position)
		_attack(loser, winner.position)
		_simulation.advance(LONGEST_FIGHT)
		assert_array(_state.soldiers.keys()).override_failure_message("%s devait battre %s" % [
			SoldiersWeapon.NAMES[pair[1]], SoldiersWeapon.NAMES[pair[3]],
		]).is_equal([winner.id])


func test_a_cannon_wrecks_buildings_and_ships_from_afar() -> void:
	var gunners: Soldiers = _state.add_soldiers(
		FRENCH_ID, Vector2(600, 0) + TestMaps.BARRACKS_OFFSET - Vector2(0, 34), SoldiersWeapon.CANNON
	)
	var port: Port = _state.ports_of(PIRATE_ID)[0]
	assert_str(_attack(gunners, Barracks.place_of(_balance, port))).is_empty()
	_simulation.advance(0.1)
	assert_float(port.building_damage[0]).is_equal(40.0)
	assert_bool(gunners.has_destination).is_false()
	var ship: Ship = _state.add_ship(PIRATE_ID, FIELD + Vector2(0, 34))
	gunners.position = FIELD
	gunners.stop()
	gunners.reload = 0.0
	_simulation.advance(0.1)
	assert_float(_balance.max_hull_of(ship) - ship.hull).is_equal(32.0)


func test_a_barrel_burns_three_seconds_then_blows_the_wall() -> void:
	var sappers: Soldiers = _place_barrel()
	assert_int(_view(FRENCH_ID).barrels.size()).is_equal(1)
	assert_float(_port.building_damage[0]).is_equal(0.0)
	assert_int(_events(FRENCH_ID, LandCombatSystem.ALERT)).is_greater(0)
	_simulation.advance(_balance.barrel_fuse_time - 0.5)
	assert_float(_port.building_damage[0]).is_equal(0.0)
	_simulation.advance(1.0)
	assert_float(_port.building_damage[0]).is_equal(_balance.barrel_damage)
	assert_dict(_state.barrels).is_empty()
	assert_int(_events(FRENCH_ID, PowderBarrelSystem.EXPLODED)).is_equal(1)
	# Un deuxième achève le bâtiment, et leur vaut de l'expérience.
	_simulation.advance(_balance.barrel_reload_time + _balance.barrel_fuse_time)
	assert_array(_port.buildings).is_empty()
	assert_int(sappers.experience).is_equal(_balance.soldiers_wreck_experience)


func test_defenders_who_reach_the_barrel_put_it_out() -> void:
	var sappers: Soldiers = _place_barrel()
	var defenders: Soldiers = _state.add_soldiers(FRENCH_ID, sappers.position - Vector2(0, 14))
	_simulation.submit(FRENCH_ID, SoldiersSystem.move_order(defenders.id, sappers.position))
	_simulation.submit(FRENCH_ID, SoldiersSystem.run_order(defenders.id))
	_simulation.advance(_balance.barrel_fuse_time + 0.5)
	assert_float(_port.building_damage[0]).is_equal(0.0)
	assert_dict(_state.barrels).is_empty()
	assert_int(_events(FRENCH_ID, PowderBarrelSystem.SNUFFED)).is_equal(1)


func test_only_those_who_see_the_place_see_the_barrel() -> void:
	_place_barrel()
	assert_int(_view(PIRATE_ID).barrels.size()).is_equal(1)
	assert_int(_view(SPANISH_ID).barrels.size()).is_equal(0)


func test_special_units_cross_the_sea_take_a_port_and_retreat() -> void:
	var map: SeaMap = CaribbeanMap.create()
	for faction: int in [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]:
		var foe: int = Faction.PIRATE if faction != Faction.PIRATE else Faction.FRENCH
		var simulation := Simulation.new(MatchConfig.create(
			[faction, foe], [map.start_positions[0], map.start_positions[1]], 1000, map,
			[map.start_ports[0], map.start_ports[1]]
		), _balance)
		var state: Match = simulation._state
		var ship: Ship = state.ships.values()[0]
		var home: Vector2 = state.ports_of(1)[0].position
		var beach: Vector2 = state.land.nearest_walkable(home, 60.0, true)
		ship.position = state.navigation.nearest_navigable(beach)
		var unit: Soldiers = state.add_soldiers(1, beach, SoldiersWeapon.special_of(faction))
		assert_str(simulation.submit(1, SoldiersSystem.embark_order(unit.id, ship.id))).is_empty()
		simulation.advance(20.0)
		assert_int(unit.ship_id).is_equal(ship.id)
		var target: Port = state.ports_of(2)[0]
		ship.position = state.navigation.nearest_navigable(target.position)
		assert_str(simulation.submit(
			1, SoldiersSystem.land_order([ship.id], target.position)
		)).is_empty()
		simulation.advance(_balance.port_capture_time + 40.0)
		assert_bool(unit.is_aboard()).is_false()
		assert_int(target.owner_id).is_equal(1)
		var before: Vector2 = unit.position
		assert_str(simulation.submit(1, SoldiersSystem.move_order(
			unit.id, state.land.nearest_walkable(before + Vector2(12, 12), 20.0)
		))).is_empty()
		simulation.advance(2.0)
		assert_vector(unit.position).is_not_equal(before)


## Des artificiers déjà contre la caserne française, et leur baril posé.
func _place_barrel() -> Soldiers:
	var wall: Vector2 = Barracks.place_of(_balance, _port)
	var sappers: Soldiers = _state.add_soldiers(
		PIRATE_ID, wall - Vector2(0, 6), SoldiersWeapon.POWDER_BARREL
	)
	_simulation.take_events(FRENCH_ID)
	assert_str(_attack(sappers, wall)).is_empty()
	_simulation.advance(Simulation.STEP)
	return sappers


func _attack(unit: Soldiers, place: Vector2) -> String:
	var answer: String = _simulation.submit(unit.owner_id, LandCombatSystem.attack_order(unit.id, place))
	# Ils chargent, comme avec un double-clic.
	_simulation.submit(unit.owner_id, SoldiersSystem.run_order(unit.id))
	return answer


func _events(player_id: int, type: StringName) -> int:
	var found: int = 0
	for event: MatchEvent in _simulation.take_events(player_id):
		found += int(event.type == type)
	return found


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())
