extends GdUnitTestSuite
## Compétences propres aux Espagnols : Flotte au trésor, Foi et Fortification. Les joueurs 1
## et 2 sont espagnols ; seul le 1 apprend. Le 3 est pirate.

const LEARNED_ID: int = 1
const OTHER_ID: int = 2
const PIRATE_ID: int = 3
const BOTH: Array[int] = [LEARNED_ID, OTHER_ID]
const PLACE: Vector2 = Vector2(14, 0)
const LONGEST_WAIT: float = 400.0

var _balance: Balance
var _simulation: Simulation
var _state: Match


func before_test() -> void:
	_balance = TestBalance.same_ships()
	_balance.port_cannon_arc = TAU  # Testé dans `port_defense_test.gd`.
	_balance.storm_count = 0
	_balance.wind_effect = 0.0
	_start(TestMaps.open_sea_with([], _ports()), _ports())


# Flotte au trésor

func test_the_royal_fifth_pays_more_for_gold_alone() -> void:
	_learn(&"royal_fifth")
	assert_int(UniqueBuilding.export_points(_state, LEARNED_ID, Goods.GOLD)).is_equal(65)
	assert_int(UniqueBuilding.export_points(_state, LEARNED_ID, Goods.FURS)).is_equal(50)
	assert_int(UniqueBuilding.export_points(_state, OTHER_ID, Goods.GOLD)).is_equal(50)


func test_a_full_port_sends_its_gold_with_an_escort() -> void:
	_learn(&"treasure_fleet")
	for player_id: int in BOTH:
		_port(player_id).stockpile = {Goods.GOLD: _limit() - 1}
	_simulation.advance(1.0)
	assert_array(_fleet()).is_empty()
	for player_id: int in BOTH:
		_port(player_id).stockpile = {Goods.GOLD: _limit()}
	_simulation.take_events(LEARNED_ID)
	_simulation.advance(0.1)
	assert_array(_fleet()).has_size(2)
	var galleon: Ship = _fleet()[0]
	assert_int(galleon.owner_id).is_equal(LEARNED_ID)
	assert_array(galleon.hold).is_equal([Goods.GOLD, Goods.GOLD, Goods.GOLD])
	assert_int(_port(LEARNED_ID).stock_of(Goods.GOLD)).is_equal(_limit() - 3)
	assert_str(_submit(
		LEARNED_ID, MovementSystem.move_order([galleon.id], Vector2.ZERO)
	)).contains("métropole")
	# L'escorte reste près de lui.
	_simulation.advance(20.0)
	assert_float(_fleet()[1].position.distance_to(galleon.position)).is_less(60.0)
	var before: int = _score(LEARNED_ID)
	galleon.position.x = _state.map.europe_edge_x() - 1.0
	_simulation.advance(0.1)
	assert_int(_score(LEARNED_ID) - before).is_equal(3 * 50)
	assert_bool(_state.ships.has(galleon.id)).is_false()
	assert_array(_event_types(LEARNED_ID)).contains(
		[TreasureFleetSystem.SENT, TreasureFleetSystem.SOLD]
	)
	# L'escorte finit seule la route.
	var escort: Ship = _fleet()[0]
	escort.position.x = _state.map.europe_edge_x() - 1.0
	_simulation.advance(0.1)
	assert_array(_fleet()).is_empty()
	assert_int(_score(LEARNED_ID) - before).is_equal(3 * 50)


func test_each_colony_sends_its_own_fleet() -> void:
	_learn(&"treasure_fleet")
	var second: Port = _state.add_port(LEARNED_ID, _port(LEARNED_ID).position + Vector2(0, 300))
	for port: Port in [_port(LEARNED_ID), second]:
		port.stockpile = {Goods.GOLD: _limit()}
	_simulation.advance(0.1)
	assert_array(_fleet()).has_size(4)


func test_the_fleet_can_be_robbed_and_its_owner_learns_it() -> void:
	_learn(&"treasure_fleet")
	_port(LEARNED_ID).stockpile = {Goods.GOLD: _limit()}
	_simulation.advance(0.1)
	var galleon: Ship = _fleet()[0]
	_state.ships.erase(_fleet()[1].id)
	galleon.position = Vector2(0, 500)
	galleon.hull = 1.0
	var raider: Ship = _state.add_ship(
		PIRATE_ID, galleon.position + Vector2(5, 0), 0.0, ShipClass.FRIGATE
	)
	var seen: Ship = PlayerView.from_dict(
		_simulation.view_for(PIRATE_ID).to_dict()
	).ships[galleon.id]
	assert_bool(seen.is_trader).is_true()
	assert_bool(seen.is_treasure).is_false()
	_simulation.take_events(LEARNED_ID)
	assert_str(_submit(
		PIRATE_ID, BoardingSystem.board_order([raider.id], galleon.id)
	)).is_empty()
	_time_until(func() -> bool: return galleon.owner_id == PIRATE_ID)
	assert_bool(galleon.is_trader or galleon.is_treasure).is_false()
	assert_array(_event_types(LEARNED_ID)).contains([TreasureFleetSystem.LOST])


func test_a_royal_escort_adds_a_frigate() -> void:
	_learn(&"treasure_fleet")
	_learn(&"royal_escort")
	_port(LEARNED_ID).stockpile = {Goods.GOLD: _limit()}
	_simulation.advance(0.1)
	assert_array(_fleet()).has_size(3)
	assert_int(_state.ships.values().filter(
		func(ship: Ship) -> bool: return ship.owner_id == LEARNED_ID
	).size()).is_equal(1 + 3)


# Foi

func test_a_relic_hides_where_soldiers_can_land_and_never_twice_nearby() -> void:
	_start_in_the_caribbean()
	_simulation.advance(0.1)
	_learn(&"relics")
	_simulation.advance(_balance.relic_first_delay - 1.0)
	assert_dict(_state.relics).is_empty()
	var last: Vector2 = Vector2.INF
	for _relic: int in 6:
		_time_until(func() -> bool: return _state.relics.has(LEARNED_ID))
		var place: Vector2 = _state.relics[LEARNED_ID].position
		assert_bool(_state.land.is_walkable(place)).is_true()
		assert_vector(SoldiersSystem.landing_beach(_state, place)).is_not_equal(
			LandNavigation.NOWHERE
		)
		for port: Vector2 in _state.map.all_ports():
			assert_float(place.distance_to(port)).is_greater_equal(_balance.relic_gap)
		if last != Vector2.INF:
			assert_float(place.distance_to(last)).is_greater_equal(_balance.relic_gap)
		last = place
		_state.relics.erase(LEARNED_ID)
		_state.players[LEARNED_ID].relic_wait = 0.0
	assert_bool(_state.relics.has(OTHER_ID)).is_false()


func test_only_its_player_knows_where_a_relic_is() -> void:
	_start_in_the_caribbean()
	_learn(&"relics")
	_time_until(func() -> bool: return _state.relics.has(LEARNED_ID))
	assert_array(_event_types(LEARNED_ID)).contains([RelicSystem.APPEARED])
	assert_array(_event_types(OTHER_ID)).not_contains([RelicSystem.APPEARED])
	var relic: Relic = _state.relics[LEARNED_ID]
	# Même avec des soldats dessus, l'autre ne la voit pas et ne la prend pas.
	_state.add_soldiers(OTHER_ID, relic.position)
	_simulation.advance(0.1)
	assert_int(relic.carrier_id).is_equal(0)
	assert_object(_view(OTHER_ID).relic).is_null()
	assert_vector(_view(LEARNED_ID).relic.position).is_equal(relic.position)


func test_soldiers_carry_a_relic_to_a_mission_for_gold() -> void:
	_start_in_the_caribbean()
	_learn(&"relics")
	_learn(&"pilgrimage")
	_learn(&"reliquary")
	var relic: Relic = _relic()
	var unit: Soldiers = _state.add_soldiers(LEARNED_ID, relic.position)
	_simulation.advance(0.1)
	assert_int(relic.carrier_id).is_equal(unit.id)
	var port: Port = _port(LEARNED_ID)
	var before: int = _score(LEARNED_ID)
	unit.position = port.position + PLACE
	_simulation.advance(0.1)
	assert_bool(_state.relics.has(LEARNED_ID)).is_true()
	port.add_building(Building.MISSION, port.position + PLACE)
	port.stockpile = {}
	_simulation.advance(0.1)
	assert_int(port.stock_of(Goods.GOLD)).is_equal(3 + 2)
	assert_int(_score(LEARNED_ID) - before).is_equal(50)
	assert_bool(_state.relics.has(LEARNED_ID)).is_false()
	assert_array(_event_types(LEARNED_ID)).contains(
		[RelicSystem.PICKED_UP, RelicSystem.DELIVERED]
	)
	_simulation.advance(_balance.relic_delay - 1.0)
	assert_bool(_state.relics.has(LEARNED_ID)).is_false()


func test_a_relic_stays_where_its_carriers_fall_and_sinks_at_sea() -> void:
	_start_in_the_caribbean()
	_learn(&"relics")
	var relic: Relic = _relic()
	var place: Vector2 = relic.position
	var unit: Soldiers = _state.add_soldiers(LEARNED_ID, place)
	_simulation.advance(0.1)
	_state.soldiers.erase(unit.id)
	_simulation.advance(0.1)
	assert_int(relic.carrier_id).is_equal(0)
	assert_vector(relic.position).is_equal(place)
	unit = _state.add_soldiers(LEARNED_ID, place)
	_simulation.advance(0.1)
	var ship: Ship = _state.add_ship(LEARNED_ID, _state.map.start_positions[0])
	unit.ship_id = ship.id
	unit.position = ship.position
	_simulation.advance(0.1)
	_state.soldiers.erase(unit.id)
	_simulation.advance(0.1)
	assert_bool(_state.relics.has(LEARNED_ID)).is_false()
	assert_array(_event_types(LEARNED_ID)).contains([RelicSystem.DROPPED, RelicSystem.LOST])


# Fortification

func test_casemates_shelter_soldiers_near_their_fort() -> void:
	_learn(&"casemates")
	var wounds: Dictionary[int, float] = {}
	for player_id: int in BOTH:
		var port: Port = _port(player_id)
		port.add_building(Building.FORT, port.position + PLACE)
		var unit: Soldiers = _state.add_soldiers(player_id, port.position + PLACE * 1.5)
		LandCombatSystem.hit_from_afar(_state, unit, 0.5)
		wounds[player_id] = unit.wounds
		var far: Soldiers = _state.add_soldiers(player_id, port.position + Vector2(0, 80))
		LandCombatSystem.hit_from_afar(_state, far, 0.5)
		assert_float(far.wounds).is_equal_approx(0.5, 0.001)
	assert_float(wounds[OTHER_ID]).is_equal_approx(0.5, 0.001)
	assert_float(wounds[LEARNED_ID]).is_equal_approx(0.5 / 1.4, 0.001)


func test_dry_powder_reloads_port_cannons_sooner() -> void:
	_learn(&"dry_powder")
	_balance.port_gun_level = 1
	for player_id: int in BOTH:
		_state.add_ship(PIRATE_ID, _port(player_id).position + Vector2(-20, 0)).hull = 1000.0
	_simulation.advance(0.1)
	assert_float(_port(OTHER_ID).cannon_reload).is_equal_approx(5.0, 0.11)
	assert_float(_port(LEARNED_ID).cannon_reload).is_equal_approx(4.0, 0.11)


func test_a_grand_fort_has_more_cannons_and_everyone_sees_it() -> void:
	_learn(&"grand_fort")
	for player_id: int in BOTH:
		var port: Port = _port(player_id)
		assert_int(port.cannons(_balance)).is_equal(0)
		port.add_building(Building.FORT, port.position + PLACE)
	assert_int(_port(OTHER_ID).cannons(_balance)).is_equal(1)
	assert_int(_port(LEARNED_ID).cannons(_balance)).is_equal(1 + 2)
	for viewer: int in [LEARNED_ID, OTHER_ID, PIRATE_ID]:
		var view: PlayerView = _view(viewer)
		assert_bool(view.ports[_port(LEARNED_ID).id].has_grand_fort).is_true()
		assert_bool(view.ports[_port(OTHER_ID).id].has_grand_fort).is_false()


static func _ports() -> Array[Vector2]:
	return [Vector2(-600, 0), Vector2(600, 0), Vector2(0, 900)]


func _start(map: SeaMap, ports: Array[Vector2]) -> void:
	var ships: Array[Vector2] = []
	for port: Vector2 in ports:
		ships.append(port + Vector2(-60, 0))
	if not map.start_positions.is_empty():
		ships = map.start_positions
	_simulation = TestFleet.without_flagships(Simulation.new(MatchConfig.create(
		[Faction.SPANISH, Faction.SPANISH, Faction.PIRATE], ships, 5000, map, ports
	), _balance))
	_state = _simulation._state


func _start_in_the_caribbean() -> void:
	var map: SeaMap = CaribbeanMap.create()
	_start(map, map.start_ports)


func _relic() -> Relic:
	_time_until(func() -> bool: return _state.relics.has(LEARNED_ID))
	return _state.relics[LEARNED_ID]


## Le galion, puis son escorte.
func _fleet() -> Array[Ship]:
	return _state.ships.values().filter(func(ship: Ship) -> bool: return ship.is_treasure)


func _limit() -> int:
	return _port(LEARNED_ID).stockpile_limit(_balance)


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())


func _event_types(player_id: int) -> Array:
	return _simulation.take_events(player_id).map(
		func(event: MatchEvent) -> StringName: return event.type
	)


## Donne cette compétence au joueur 1, par l'ordre normal, et ouvre d'abord son étage.
func _learn(skill_id: StringName) -> void:
	var skill: Skill = Balance.skill_list[skill_id]
	var player: Player = _state.players[LEARNED_ID]
	player.specialty = skill.specialties[0]
	player.skill_points = 10
	var needs: Array[int] = _balance.skill_stage_needs
	_balance.skill_stage_needs = [0, 0, 0]
	assert_str(_submit(LEARNED_ID, SkillSystem.learn_order(skill))).is_empty()
	_balance.skill_stage_needs = needs


func _time_until(is_done: Callable) -> float:
	var time: float = 0.0
	while time < LONGEST_WAIT and not is_done.call():
		_simulation.advance(Simulation.STEP)
		time += Simulation.STEP
	assert_float(time).is_less(LONGEST_WAIT)
	return time


func _submit(player_id: int, order: Order) -> String:
	return _simulation.submit(player_id, order)


func _score(player_id: int) -> int:
	return _state.players[player_id].score


func _port(player_id: int) -> Port:
	return _state.ports_of(player_id)[0]
