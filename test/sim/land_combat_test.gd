extends GdUnitTestSuite
## Combat à terre. Sans île, on marche partout sauf dans les ports : le joueur 1 est
## français, le 2 pirate. Les montagnes demandent la vraie carte.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const FRENCH_PORT: Vector2 = Vector2(0, 0)
const PIRATE_PORT: Vector2 = Vector2(600, 0)
## Loin de tout.
const FIELD: Vector2 = Vector2(300, 300)
const MINE: Vector2 = Vector2(0, 50)

var _balance: Balance
var _simulation: Simulation
var _state: Match


func before_test() -> void:
	_balance = Balance.new()
	_balance.storm_count = 0
	for weapon: int in _balance.weapon_effects:
		_balance.weapon_effects[weapon] = {}  # Les armes sont testées à part.
	var map := SeaMap.open_sea()
	map.deposits.append(Deposit.create(Goods.GOLD, MINE))
	_simulation = TestFleet.without_flagships(Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(0, -300), Vector2(600, -300)],
		1000, map, [FRENCH_PORT, PIRATE_PORT]
	), _balance))
	TestMaps.open_everything(_simulation)
	_state = _simulation._state


func test_two_units_in_range_shoot_and_fall_one_by_one() -> void:
	var ours: Soldiers = _add(FRENCH_ID, FIELD)
	var theirs: Soldiers = _add(PIRATE_ID, FIELD + Vector2(_balance.soldiers_range - 1.0, 0))
	var seen: Array[int] = [ours.count]
	for step: int in 60:
		_simulation.advance(1.0)
		if ours.count != seen.back():
			seen.append(ours.count)
	assert_int(ours.count).is_equal(theirs.count)
	assert_array(seen).contains([6, 5, 4, 3, 2, 1])
	assert_int(ours.count).is_less(2)


func test_out_of_range_nobody_shoots() -> void:
	var ours: Soldiers = _add(FRENCH_ID, FIELD)
	_add(PIRATE_ID, FIELD + Vector2(_balance.soldiers_range + 2.0, 0))
	_simulation.advance(20.0)
	assert_int(ours.count).is_equal(_balance.soldiers_per_unit)


## Deux unités contre deux : celui qui concentre ses tirs l'emporte.
func test_choosing_the_same_target_wins_the_fight() -> void:
	var gap := Vector2(16, 0)
	var ours: Array[Soldiers] = [_add(FRENCH_ID, FIELD), _add(FRENCH_ID, FIELD + Vector2(0, 10))]
	var theirs: Array[Soldiers] = [
		_add(PIRATE_ID, FIELD + gap), _add(PIRATE_ID, FIELD + gap + Vector2(0, 10)),
	]
	for unit: Soldiers in ours:
		assert_str(_attack(unit, theirs[0].position)).is_empty()
	_simulation.advance(90.0)
	assert_int(_total(FRENCH_ID)).is_greater(0)
	assert_int(_total(PIRATE_ID)).is_equal(0)


func test_a_retreat_saves_the_survivors() -> void:
	var ours: Soldiers = _add(FRENCH_ID, FIELD)
	var theirs: Soldiers = _add(PIRATE_ID, FIELD + Vector2(15, 0))
	_simulation.advance(5.0)
	var left: int = ours.count
	assert_int(left).is_between(3, 5)
	_simulation.submit(FRENCH_ID, SoldiersSystem.move_order(ours.id, FIELD - Vector2(80, 0)))
	_simulation.advance(1.0)
	var enemy_count: int = theirs.count
	_simulation.advance(30.0)
	assert_int(ours.count).is_between(left - 2, left)
	assert_int(theirs.count).is_equal(enemy_count)


func test_they_go_after_a_chosen_target_then_stop_to_shoot() -> void:
	var ours: Soldiers = _add(FRENCH_ID, FIELD)
	var theirs: Soldiers = _add(PIRATE_ID, FIELD + Vector2(50, 0))
	assert_str(_attack(ours, theirs.position + Vector2(2, 0))).is_empty()
	_simulation.advance(9.0)
	assert_bool(ours.has_destination).is_false()
	assert_float(ours.position.distance_to(theirs.position)).is_between(
		_balance.soldiers_range - 2.0, _balance.soldiers_range
	)
	assert_int(theirs.count).is_less(_balance.soldiers_per_unit)
	assert_int(ours.target_id).is_equal(theirs.id)
	# Elle s'enfuit : ils la suivent, puis la perdent de vue.
	theirs.position += Vector2(30, 0)
	_simulation.advance(1.0)
	assert_bool(ours.has_destination).is_true()
	theirs.position += Vector2(500, 0)
	_simulation.advance(1.0)
	assert_int(ours.target_id).is_equal(0)


func test_an_attack_order_never_reveals_a_hidden_enemy() -> void:
	var ours: Soldiers = _add(FRENCH_ID, FIELD)
	var hidden: Soldiers = _add(PIRATE_ID, FIELD + Vector2(_balance.soldiers_vision + 40.0, 0))
	var nobody: String = _attack(ours, FIELD - Vector2(30, 0))
	assert_str(nobody).is_equal("Aucun ennemi ici")
	assert_str(_attack(ours, hidden.position)).is_equal(nobody)
	var stranger: Order = LandCombatSystem.attack_order(hidden.id, FIELD)
	assert_str(_simulation.submit(FRENCH_ID, stranger)).is_equal("Ces soldats ne sont pas à vous")


func test_soldiers_see_around_them_ashore() -> void:
	var enemy: Soldiers = _add(PIRATE_ID, FIELD)
	assert_bool(_view(FRENCH_ID).soldiers.has(enemy.id)).is_false()
	_add(FRENCH_ID, FIELD + Vector2(_balance.soldiers_vision - 5.0, 0))
	assert_bool(_view(FRENCH_ID).soldiers.has(enemy.id)).is_true()


func test_a_building_stops_the_shots() -> void:
	var ours: Soldiers = _add(FRENCH_ID, FIELD)
	var theirs: Soldiers = _add(PIRATE_ID, FIELD + Vector2(18, 0))
	_state.ports_of(PIRATE_ID)[0].add_building(Building.WAREHOUSE, FIELD + Vector2(9, 0))
	_simulation.advance(20.0)
	assert_int(ours.count + theirs.count).is_equal(2 * _balance.soldiers_per_unit)
	# Désignée, la cible se contourne.
	assert_str(_attack(ours, theirs.position)).is_empty()
	_simulation.advance(20.0)
	assert_int(theirs.count).is_less(_balance.soldiers_per_unit)


func test_a_mountain_stops_the_shots() -> void:
	var map: SeaMap = CaribbeanMap.create()
	var state := Match.new(_balance, 1000, map)
	var blocked: int = 0
	var clear: int = 0
	for relief: Relief in map.reliefs().slice(0, 4):
		var area: Rect2 = relief.area()
		for x: int in range(0, int(area.size.x), 20):
			for y: int in range(0, int(area.size.y), 20):
				var from: Vector2 = area.position + Vector2(x, y)
				var to: Vector2 = from + Vector2(_balance.soldiers_range, 0)
				var middle: Vector2 = from.lerp(to, 0.5)
				var ends: float = maxf(map.height_at(from), map.height_at(to))
				if ends <= 0.0:
					continue
				if map.height_at(middle) > ends + LineOfFire.EYE_HEIGHT:
					assert_bool(LineOfFire.is_clear(state, from, to)).is_false()
					blocked += 1
				clear += int(LineOfFire.is_clear(state, from, to))
	assert_int(blocked).is_greater(5)
	assert_int(clear).is_greater(50)


func test_attacked_settlers_run_home_then_go_back_to_work() -> void:
	var unit: Settlers = _settlers(FRENCH_ID)
	unit.goods = Goods.GOLD
	_simulation.advance(40.0)
	assert_vector(unit.position).is_equal(MINE)
	var raiders: Soldiers = _add(PIRATE_ID, MINE + Vector2(0, 15))
	_simulation.advance(0.2)
	assert_bool(unit.is_fleeing()).is_true()
	assert_int(unit.count).is_equal(3)
	assert_int(unit.trip_goods).is_equal(Goods.NONE)
	assert_bool(_view(PIRATE_ID).settlers[unit.id].is_fleeing()).is_true()
	_simulation.advance(10.0)
	assert_vector(unit.position).is_equal(FRENCH_PORT)
	assert_int(unit.count).is_greater(0)
	_state.soldiers.erase(raiders.id)
	_simulation.advance(_balance.settlers_shelter_time)
	assert_bool(unit.is_fleeing()).is_false()
	assert_int(unit.count).is_equal(_balance.settlers_per_unit)
	assert_int(unit.trip_goods).is_equal(Goods.GOLD)


func test_a_worksite_waits_for_the_settlers_who_fled() -> void:
	var unit: Settlers = _settlers(FRENCH_ID)
	unit.end_trip()
	unit.building = Building.HOUSE
	unit.building_place = Vector2(-30, 0)
	unit.building_time_left = 60.0
	_simulation.advance(15.0)
	assert_bool(unit.is_working).is_true()
	var raiders: Soldiers = _add(PIRATE_ID, Vector2(-42, 0))
	_simulation.advance(0.2)
	_state.soldiers.erase(raiders.id)
	var left: float = unit.building_time_left
	_simulation.advance(10.0)
	assert_float(unit.building_time_left).is_equal(left)
	_simulation.advance(_balance.settlers_shelter_time + 80.0)
	assert_bool(_state.ports_of(FRENCH_ID)[0].has_building(Building.HOUSE)).is_true()


func test_a_lost_settlers_unit_is_replaced_later() -> void:
	var port: Port = _state.ports_of(FRENCH_ID)[0]
	var unit: Settlers = _settlers(FRENCH_ID)
	unit.goods = Goods.GOLD
	_simulation.advance(40.0)
	unit.count = 1
	_add(PIRATE_ID, MINE + Vector2(0, 15))
	_simulation.advance(0.2)
	assert_array(_state.settlers_of(port)).is_empty()
	assert_float(_view(FRENCH_ID).ports[port.id].settlers_due[0]).is_greater(100.0)
	assert_array(Array(_view(PIRATE_ID).ports[port.id].settlers_due)).is_empty()
	_simulation.advance(_balance.settlers_return_time - 2.0)
	assert_array(_state.settlers_of(port)).is_empty()
	_simulation.advance(3.0)
	assert_array(_state.settlers_of(port)).has_size(1)


func test_they_hit_a_ship_near_the_shore_and_can_sink_it() -> void:
	var ship: Ship = _state.ships.values()[0]
	ship.position = FIELD + Vector2(15, 0)
	var unit: Soldiers = _add(PIRATE_ID, FIELD)
	assert_str(_attack(unit, ship.position)).is_empty()
	var hull: float = ship.hull
	_simulation.advance(0.1)
	assert_float(hull - ship.hull).is_equal_approx(
		_balance.soldiers_per_unit * _balance.soldiers_ship_damage, 2.0
	)
	ship.hull = 1.0
	_simulation.advance(_balance.soldiers_reload_time + 0.1)
	assert_bool(_state.ships.has(ship.id)).is_false()


func test_an_attacked_player_is_warned_once_without_learning_who_shoots() -> void:
	var unit: Settlers = _settlers(FRENCH_ID)
	unit.goods = Goods.GOLD
	_simulation.advance(40.0)
	_simulation.take_events(FRENCH_ID)
	_simulation.take_events(PIRATE_ID)
	# Personne ne les voit tirer.
	_balance.port_vision = 5.0
	_add(PIRATE_ID, MINE + Vector2(0, 15))
	_simulation.advance(6.0)
	var types: Array = _simulation.take_events(FRENCH_ID).map(
		func(event: MatchEvent) -> StringName: return event.type
	)
	assert_array(types).contains_exactly([LandCombatSystem.ALERT])
	assert_array(_simulation.take_events(PIRATE_ID).map(
		func(event: MatchEvent) -> StringName: return event.type
	)).contains([LandCombatSystem.FIRED]).not_contains([LandCombatSystem.ALERT])


func test_a_unit_refills_near_a_barracks_for_food() -> void:
	var port: Port = _state.ports_of(FRENCH_ID)[0]
	port.stockpile = {}
	TestMaps.add_barracks(_state)
	var unit: Soldiers = _add(FRENCH_ID, FRENCH_PORT + Vector2(80, 0))
	var order: Order = LandCombatSystem.refill_order(unit.id)
	assert_str(_simulation.submit(FRENCH_ID, order)).is_equal("Unité au complet")
	unit.count = 3
	assert_str(_simulation.submit(FRENCH_ID, order)).contains("nourriture")
	port.stockpile = {Goods.FOOD: 2}
	assert_str(_simulation.submit(FRENCH_ID, order)).is_empty()
	assert_bool(_view(FRENCH_ID).soldiers[unit.id].is_refilling).is_true()
	_simulation.advance(80.0)
	assert_float(unit.position.distance_to(Barracks.place_of(port))).is_less(_balance.soldiers_refill_range)
	assert_int(unit.count).is_equal(5)
	assert_int(port.stock_of(Goods.FOOD)).is_equal(0)
	assert_bool(unit.is_refilling).is_false()


func test_soldiers_of_an_absent_player_still_defend_themselves() -> void:
	var ours: Soldiers = _add(FRENCH_ID, FIELD)
	_simulation.set_absent(FRENCH_ID, true)
	var theirs: Soldiers = _add(PIRATE_ID, FIELD + Vector2(15, 0))
	_simulation.advance(1.0)
	assert_int(theirs.count).is_less(_balance.soldiers_per_unit)
	assert_bool(ours.has_destination).is_false()


func _add(player_id: int, place: Vector2) -> Soldiers:
	return _state.add_soldiers(player_id, place)


func _attack(unit: Soldiers, place: Vector2) -> String:
	return _simulation.submit(unit.owner_id, LandCombatSystem.attack_order(unit.id, place))


func _total(player_id: int) -> int:
	var total: int = 0
	for unit: Soldiers in _state.soldiers.values():
		if unit.owner_id == player_id:
			total += unit.count
	return total


func _settlers(player_id: int) -> Settlers:
	return _state.settlers_of(_state.ports_of(player_id)[0])[0]


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())
