extends GdUnitTestSuite
## Compétences propres aux pirates : Contrebande, Piraterie et Militaire. Les joueurs 1 et 2
## sont pirates ; seul le 1 apprend. Le 3 est français.

const LEARNED_ID: int = 1
const OTHER_ID: int = 2
const FRENCH_ID: int = 3
const BOTH: Array[int] = [LEARNED_ID, OTHER_ID]
const PORTS: Array[Vector2] = [Vector2(-600, 0), Vector2(600, 0), Vector2(0, 900)]
const FIELDS: Dictionary[int, Vector2] = {1: Vector2(-600, 500), 2: Vector2(600, 500)}
const PLACE: Vector2 = Vector2(15, 0)
const LONGEST_WAIT: float = 400.0

var _balance: Balance
var _simulation: Simulation
var _state: Match


func before_test() -> void:
	_balance = TestBalance.same_ships()
	_balance.storm_count = 0
	_balance.wind_effect = 0.0
	_balance.port_cannon_damage = 0.0
	_balance.cart_speed = 1000.0
	var ships: Array[Vector2] = []
	for port: Vector2 in PORTS:
		ships.append(port + Vector2(-60, 0))
	_simulation = TestFleet.without_flagships(Simulation.new(MatchConfig.create(
		[Faction.PIRATE, Faction.PIRATE, Faction.FRENCH], ships, 5000,
		TestMaps.open_sea_with([], PORTS), PORTS
	), _balance))
	_state = _simulation._state


# Contrebande

func test_only_who_unlocked_it_has_a_smugglers_post() -> void:
	_learn(&"smugglers_post")
	for player_id: int in [LEARNED_ID, OTHER_ID, FRENCH_ID]:
		var port: Port = _port(player_id)
		for goods: int in Goods.ALL:
			port.stockpile[goods] = 20
		var refusal: String = _submit(player_id, BuildingSystem.build_order(
			port.id, Building.SMUGGLERS_POST, port.position + PLACE
		))
		var offered: Array[int] = Building.of_player(
			_simulation.view_for(player_id).balance(), player_id, _state.faction_of(player_id)
		)
		assert_bool(Building.SMUGGLERS_POST in offered).is_equal(player_id == LEARNED_ID)
		if player_id == LEARNED_ID:
			assert_str(refusal).is_empty()
		else:
			assert_str(refusal).contains("Il faut la compétence « Comptoir pirate »")
	TestMaps.finish_works(_simulation)
	assert_bool(_port(LEARNED_ID).has_building(Building.SMUGGLERS_POST)).is_true()


func test_a_smuggler_trades_stolen_goods_for_gold_and_points() -> void:
	_learn(&"smugglers_post")
	for player_id: int in BOTH:
		_give_post(player_id, 2).stockpile = {Goods.FURS: 1, Goods.SPICES: 3, Goods.WOOD: 3}
	_simulation.take_events(LEARNED_ID)
	_simulation.advance(1.0)
	# Pris par un joueur qui n'a pas la compétence, le comptoir reste fermé.
	assert_int(_smugglers().size()).is_equal(1)
	var ship: Ship = _smugglers()[0]
	assert_int(ship.owner_id).is_equal(LEARNED_ID)
	assert_array(ship.hold).is_equal([Goods.GOLD, Goods.GOLD, Goods.GOLD, Goods.GOLD])
	assert_str(_submit(
		LEARNED_ID, MovementSystem.move_order([ship.id], Vector2.ZERO)
	)).contains("métropole")
	var port: Port = _port(LEARNED_ID)
	var before: int = _score(LEARNED_ID)
	ship.position = port.position + Vector2(90, 0)
	_time_until(func() -> bool: return ship.trade_port_id == 0)
	assert_int(port.stock_of(Goods.GOLD)).is_equal(4)
	assert_int(port.stock_of(Goods.SPICES) + port.stock_of(Goods.FURS)).is_equal(2)
	assert_int(port.stock_of(Goods.WOOD)).is_equal(3)
	assert_int(_score(LEARNED_ID)).is_equal(before)
	_simulation.advance(_balance.trader_quay_time + 0.5)
	assert_int(_score(LEARNED_ID) - before).is_equal(2 * 25)
	assert_array(_simulation.take_events(LEARNED_ID).map(
		func(event: MatchEvent) -> StringName: return event.type
	)).contains([SmugglerSystem.CALLED, SmugglerSystem.SOLD])


func test_smugglers_come_every_five_minutes_and_sooner_with_night_runs() -> void:
	_learn(&"smugglers_post")
	_give_post(LEARNED_ID).stockpile = {Goods.FURS: 3}
	_simulation.advance(0.1)
	_state.ships.erase(_smugglers()[0].id)
	_simulation.advance(_balance.smuggler_delay - 2.0)
	assert_array(_smugglers()).is_empty()
	_simulation.advance(3.0)
	assert_array(_smugglers()).has_size(1)
	_learn(&"night_runs")
	_learn(&"hidden_holds")
	_state.ships.erase(_smugglers()[0].id)
	_port(LEARNED_ID).smuggler_wait = 0.0
	_simulation.advance(0.1)
	assert_array(_smugglers()[0].hold).has_size(2 + 2)
	_state.ships.erase(_smugglers()[0].id)
	_simulation.advance(_balance.smuggler_delay / 1.5 + 1.0)
	assert_array(_smugglers()).has_size(1)


func test_each_colony_has_its_own_smuggler() -> void:
	_learn(&"smugglers_post")
	var first: Port = _give_post(LEARNED_ID)
	first.stockpile = {Goods.FURS: 3}
	var second: Port = _state.add_port(LEARNED_ID, first.position + Vector2(0, 300))
	second.add_building(Building.SMUGGLERS_POST, second.position + Vector2(0, 20))
	second.stockpile = {Goods.FURS: 3}
	_simulation.advance(0.1)
	assert_array(_smugglers().map(
		func(ship: Ship) -> int: return ship.trade_port_id
	)).contains_exactly_in_any_order([first.id, second.id])


func test_a_smuggler_can_be_intercepted_like_a_merchant_ship() -> void:
	_learn(&"smugglers_post")
	_give_post(LEARNED_ID).stockpile = {Goods.FURS: 3}
	_simulation.advance(0.1)
	var ship: Ship = _smugglers()[0]
	ship.position = Vector2(0, 500)
	ship.trade_port_id = 0
	ship.hull = 1.0
	var raider: Ship = _state.add_ship(
		OTHER_ID, ship.position + Vector2(5, 0), 0.0, ShipClass.FRIGATE
	)
	var seen: Ship = PlayerView.from_dict(
		_simulation.view_for(OTHER_ID).to_dict()
	).ships[ship.id]
	assert_bool(seen.is_trader).is_true()
	assert_bool(seen.is_smuggler).is_false()
	var before: int = _score(OTHER_ID)
	assert_str(_submit(
		OTHER_ID, BoardingSystem.board_order([raider.id], ship.id)
	)).is_empty()
	_time_until(func() -> bool: return ship.owner_id == OTHER_ID)
	assert_bool(ship.is_trader or ship.is_smuggler).is_false()
	assert_int(_score(OTHER_ID) - before).is_equal(
		_balance.boarding_points + 2 * _balance.stolen_cargo_points
	)


func test_boarded_cargo_goes_to_the_post_while_there_is_room() -> void:
	_learn(&"smugglers_post")
	for player_id: int in BOTH:
		var port: Port = _give_post(player_id)
		port.stockpile = {Goods.FURS: port.stockpile_limit(_balance) - 1}
		_board(player_id, [Goods.FURS, Goods.FURS, Goods.SPICES, Goods.WOOD])
		var is_open: bool = player_id == LEARNED_ID
		assert_int(port.stock_of(Goods.FURS)).is_equal(
			port.stockpile_limit(_balance) - (0 if is_open else 1)
		)
		assert_int(port.stock_of(Goods.SPICES)).is_equal(1 if is_open else 0)
		assert_int(port.stock_of(Goods.WOOD)).is_equal(0)


# Piraterie

## Un navire qui attaque se tient à 19 unités avec des canons courts : elle doit y servir.
func test_point_blank_only_helps_from_close() -> void:
	assert_float(_balance.close_distance).is_greater(_balance.attack_distance_of(
		_state.ships.values()[0]
	))
	TestBalance.sure_shots(_balance)
	_learn(&"point_blank")
	for distance: float in [12.0, 22.0, 28.0]:
		var damage: Array[float] = []
		for player_id: int in BOTH:
			var shooter: Ship = _state.add_ship(player_id, FIELDS[player_id])
			var target: Ship = _state.add_ship(
				FRENCH_ID, shooter.position + shooter.larboard() * distance
			)
			var before: float = target.hull
			_simulation.advance(Simulation.STEP)
			damage.append(before - target.hull)
			_state.ships.erase(shooter.id)
			_state.ships.erase(target.id)
		assert_float(damage[1]).is_greater(0.0)
		assert_float(damage[0] / damage[1]).is_equal_approx(1.25 if distance < 24.0 else 1.0, 0.01)


func test_plunder() -> void:
	_learn(&"plunder")
	var points: Array[int] = []
	for player_id: int in BOTH:
		var before: int = _score(player_id)
		_board(player_id, [Goods.FURS, Goods.FURS])
		points.append(_score(player_id) - before)
	assert_int(points[0] - points[1]).is_equal(2 * 25)


# Militaire

func test_deserters_join_for_free_in_their_own_uniform() -> void:
	_simulation.advance(5.0)
	_learn(&"deserters")
	_simulation.take_events(LEARNED_ID)
	_simulation.advance(_balance.deserters_delay - 1.0)
	assert_array(_units(LEARNED_ID)).is_empty()
	_simulation.advance(2.0)
	assert_array(_units(OTHER_ID)).is_empty()
	var unit: Soldiers = _units(LEARNED_ID)[0]
	assert_int(unit.level).is_equal(2)
	assert_array([Faction.FRENCH, Faction.SPANISH]).contains([unit.faction])
	assert_int(unit.weapon).is_equal(SoldiersWeapon.special_of(unit.faction))
	assert_int(unit.count).is_equal(_balance.unit_size_of(unit))
	assert_bool(_state.land.is_walkable(unit.position)).is_true()
	assert_array(_simulation.take_events(LEARNED_ID).map(
		func(event: MatchEvent) -> StringName: return event.type
	)).contains([DesertersSystem.JOINED])
	# Leur tenue passe par le réseau, et ils gardent leur arme.
	var view: PlayerView = PlayerView.from_dict(_simulation.view_for(LEARNED_ID).to_dict())
	assert_int(view.soldiers[unit.id].faction).is_equal(unit.faction)
	assert_str(_submit(
		LEARNED_ID, WeaponSystem.equip_order(unit.id, SoldiersWeapon.SABRE)
	)).contains("garde son arme")


func test_deserters_wait_for_a_place_in_the_army() -> void:
	_learn(&"deserters")
	for _unit: int in _balance.max_soldiers:
		_state.add_soldiers(LEARNED_ID, _port(LEARNED_ID).position)
	_simulation.advance(_balance.deserters_delay + 5.0)
	assert_array(_units(LEARNED_ID)).has_size(_balance.max_soldiers)
	_state.soldiers.erase(_units(LEARNED_ID)[0].id)
	_simulation.advance(1.0)
	assert_array(_units(LEARNED_ID)).has_size(_balance.max_soldiers)
	assert_bool(_units(LEARNED_ID).any(
		func(unit: Soldiers) -> bool: return unit.faction != Faction.PIRATE
	)).is_true()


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


func _give_post(player_id: int, level: int = 1) -> Port:
	var port: Port = _port(player_id)
	port.add_building(Building.SMUGGLERS_POST, port.position + PLACE)
	port.building_levels[-1] = level
	return port


## Secondes pour aborder un navire français qui porte cela.
func _board(player_id: int, hold: Array[int]) -> float:
	var raider: Ship = _state.add_ship(player_id, FIELDS[player_id], 0.0, ShipClass.FRIGATE)
	var target: Ship = _state.add_ship(
		FRENCH_ID, raider.position + Vector2(5, 0), 0.0, ShipClass.GALLEON
	)
	target.hold.assign(hold)
	target.hull = 1.0
	assert_str(_submit(
		player_id, BoardingSystem.board_order([raider.id], target.id)
	)).is_empty()
	return _time_until(func() -> bool: return target.owner_id == player_id)


func _smugglers() -> Array[Ship]:
	return _state.ships.values().filter(func(ship: Ship) -> bool: return ship.is_smuggler)


func _units(player_id: int) -> Array[Soldiers]:
	return _state.soldiers.values().filter(
		func(unit: Soldiers) -> bool: return unit.owner_id == player_id
	)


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
