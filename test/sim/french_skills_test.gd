extends GdUnitTestSuite
## Compétences propres aux Français : Marine royale, Corsaire et Compagnie des Indes. Les
## joueurs 1 et 2 sont français ; seul le 1 apprend. Le 3 est pirate.

const LEARNED_ID: int = 1
const OTHER_ID: int = 2
const PIRATE_ID: int = 3
const BOTH: Array[int] = [LEARNED_ID, OTHER_ID]
const PORTS: Array[Vector2] = [Vector2(-600, 0), Vector2(600, 0), Vector2(0, 900)]
const FIELDS: Dictionary[int, Vector2] = {1: Vector2(-600, 500), 2: Vector2(600, 500)}
const LONGEST_WAIT: float = 400.0

var _balance: Balance
var _simulation: Simulation
var _state: Match


func before_test() -> void:
	_balance = TestBalance.same_ships()
	_balance.storm_count = 0
	_balance.wind_effect = 0.0
	_balance.port_cannon_damage = 0.0
	var ships: Array[Vector2] = []
	for port: Vector2 in PORTS:
		ships.append(port + Vector2(-60, 0))
	_simulation = TestFleet.without_flagships(Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.FRENCH, Faction.PIRATE], ships, 5000,
		TestMaps.open_sea_with([], PORTS), PORTS
	), _balance))
	_state = _simulation._state


# Marine royale

func test_royal_shipwrights_make_only_the_ship_of_the_line_cheaper() -> void:
	_learn(&"royal_shipwrights")
	for ship_class: int in [ShipClass.SHIP_OF_THE_LINE, ShipClass.FRIGATE]:
		var paid: Array[int] = []
		for player_id: int in BOTH:
			var port: Port = _port(player_id)
			for goods: int in Goods.ALL:
				port.stockpile[goods] = 20
			var ship: Ship = _add_ship(player_id, port.position + Vector2(20, 0), ShipClass.SMALL)
			ship.experience = _balance.class_experience
			var before: int = _total(port)
			assert_str(_submit(
				player_id, ShipClassSystem.choose_order(ship.id, ship_class)
			)).is_empty()
			paid.append(before - _total(port))
		assert_int(paid[1]).is_equal(Cost.units(_balance.class_cost))
		assert_int(paid[1] - paid[0]).is_equal(
			2 if ship_class == ShipClass.SHIP_OF_THE_LINE else 0
		)


func test_heavy_guns_serve_only_big_ships() -> void:
	TestBalance.sure_shots(_balance)
	_learn(&"heavy_guns")
	for ship_class: int in [ShipClass.SHIP_OF_THE_LINE, ShipClass.SMALL]:
		var damage: Array[float] = []
		for player_id: int in BOTH:
			var shooter: Ship = _add_ship(player_id, FIELDS[player_id], ship_class)
			var target: Ship = _add_ship(
				PIRATE_ID, shooter.position + shooter.larboard() * 20.0, ShipClass.GALLEON
			)
			var before: float = target.hull
			_simulation.advance(0.5)
			damage.append(before - target.hull)
			_state.ships.erase(shooter.id)
			_state.ships.erase(target.id)
		assert_float(damage[1]).is_greater(0.0)
		assert_float(damage[0] / damage[1]).is_equal_approx(
			1.2 if ship_class == ShipClass.SHIP_OF_THE_LINE else 1.0, 0.01
		)


func test_tall_decks_strengthen_only_big_ships() -> void:
	var big: Ship = _add_ship(LEARNED_ID, FIELDS[LEARNED_ID], ShipClass.GALLEON)
	var small: Ship = _add_ship(
		LEARNED_ID, FIELDS[LEARNED_ID] + Vector2(60, 0), ShipClass.SMALL
	)
	var full: float = big.hull
	var small_hull: float = small.hull
	big.hull *= 0.5
	_learn(&"tall_decks")
	# Même part de dégâts qu'avant.
	assert_float(big.hull).is_equal_approx(full * 1.2 * 0.5, 0.01)
	assert_float(_balance.max_hull_of(big)).is_equal_approx(full * 1.2, 0.01)
	assert_float(small.hull).is_equal_approx(small_hull, 0.01)
	# Un adversaire n'apprend rien de la coque qu'il voit.
	_add_ship(OTHER_ID, big.position + Vector2(0, 60), ShipClass.SMALL)
	var seen: Ship = _simulation.view_for(OTHER_ID).ships[big.id]
	assert_float(seen.hull).is_equal_approx(full * 0.5, 0.01)


# Corsaire

func test_only_a_letter_of_marque_lets_the_french_board() -> void:
	_learn(&"letter_of_marque")
	for player_id: int in BOTH:
		var raider: Ship = _add_ship(player_id, FIELDS[player_id], ShipClass.FRIGATE)
		var target: Ship = _add_ship(
			PIRATE_ID, raider.position + Vector2(5, 0), ShipClass.FRIGATE
		)
		target.hull = 1.0
		var before: int = _score(player_id)
		var refusal: String = _submit(
			player_id, BoardingSystem.board_order([raider.id], target.id)
		)
		assert_bool(BoardingSystem.can_board(
			_simulation.view_for(player_id).balance(), raider, Faction.FRENCH
		)).is_equal(player_id == LEARNED_ID)
		if player_id == OTHER_ID:
			assert_str(refusal).contains("Seuls les pirates, les corsaires")
			assert_int(target.owner_id).is_equal(PIRATE_ID)
			continue
		assert_str(refusal).is_empty()
		_simulation.advance(_balance.boarding_time_of(raider) + 1.0)
		assert_int(target.owner_id).is_equal(LEARNED_ID)
		assert_int(_score(player_id) - before).is_equal(_balance.boarding_points)


func test_boarding_hooks_and_prize_share() -> void:
	_learn(&"letter_of_marque")
	_state.players[OTHER_ID].skills.assign([&"letter_of_marque"])
	_learn(&"boarding_hooks")
	_learn(&"prize_share")
	var times: Array[float] = []
	var points: Array[int] = []
	for player_id: int in BOTH:
		var raider: Ship = _add_ship(player_id, FIELDS[player_id], ShipClass.FRIGATE)
		var target: Ship = _add_ship(
			PIRATE_ID, raider.position + Vector2(5, 0), ShipClass.FRIGATE
		)
		target.hull = 1.0
		var before: int = _score(player_id)
		_submit(player_id, BoardingSystem.board_order([raider.id], target.id))
		times.append(_time_until(func() -> bool: return target.owner_id == player_id))
		points.append(_score(player_id) - before)
	assert_float(times[1] / times[0]).is_equal_approx(1.4, 0.05)
	assert_int(points[0] - points[1]).is_equal(25)


# Compagnie des Indes

func test_a_company_ship_sells_what_fills_a_port() -> void:
	var port: Port = _fill_with_furs(LEARNED_ID)
	_fill_with_furs(OTHER_ID)
	_simulation.advance(1.0)
	assert_object(_company_ship()).is_null()
	_learn(&"company_ship")
	_simulation.take_events(LEARNED_ID)
	_simulation.advance(1.0)
	var ship: Ship = _company_ship()
	assert_int(ship.owner_id).is_equal(LEARNED_ID)
	assert_str(_submit(LEARNED_ID, MovementSystem.move_order(
		[ship.id], Vector2.ZERO
	))).contains("métropole")
	var before: int = _score(LEARNED_ID)
	var full: int = port.stock_of(Goods.FURS)
	ship.position = port.position + Vector2(90, 0)
	_time_until(func() -> bool: return not ship.hold.is_empty())
	assert_int(port.stock_of(Goods.FURS)).is_equal(full - _balance.company_load)
	# Rien n'est gagné avant qu'il quitte le quai.
	assert_int(_score(LEARNED_ID)).is_equal(before)
	_simulation.advance(_balance.trader_quay_time + 0.5)
	assert_int(_score(LEARNED_ID) - before).is_equal(
		_balance.company_load * (_balance.export_points + 10)
	)
	assert_array(_simulation.take_events(LEARNED_ID).map(
		func(event: MatchEvent) -> StringName: return event.type
	)).contains([CompanySystem.CALLED, CompanySystem.SOLD])
	# Le suivant attend son départ, puis le délai.
	_fill_with_furs(LEARNED_ID)
	ship.position = Vector2(_state.map.bounds.end.x - 5.0, ship.position.y)
	_time_until(func() -> bool: return not _state.ships.has(ship.id))
	_simulation.advance(_balance.company_delay - 2.0)
	assert_object(_company_ship()).is_null()
	_simulation.advance(4.0)
	assert_object(_company_ship()).is_not_null()


func test_each_colony_calls_its_own_company_ship() -> void:
	_learn(&"company_ship")
	var first: Port = _fill_with_furs(LEARNED_ID)
	var second: Port = _state.add_port(LEARNED_ID, first.position + Vector2(0, 300))
	second.stockpile = first.stockpile.duplicate()
	_simulation.advance(1.0)
	var called: Array = _state.ships.values().filter(
		func(ship: Ship) -> bool: return ship.is_company
	).map(func(ship: Ship) -> int: return ship.trade_port_id)
	assert_array(called).contains_exactly_in_any_order([first.id, second.id])


func test_the_company_leaves_what_a_player_needs_to_build() -> void:
	var port: Port = _fill_with_furs(LEARNED_ID)
	port.stockpile[Goods.FURS] -= 1
	port.stockpile[Goods.WOOD] = 20
	_learn(&"company_ship")
	_simulation.advance(2.0)
	assert_object(_company_ship()).is_null()
	port.stockpile[Goods.FURS] += 1
	_simulation.advance(1.0)
	var ship: Ship = _company_ship()
	# Le joueur s'en est servi avant son arrivée : il repart à vide, sans points.
	port.stockpile[Goods.FURS] = 0
	var before: int = _score(LEARNED_ID)
	ship.position = port.position + Vector2(90, 0)
	_time_until(func() -> bool: return ship.trade_port_id == 0)
	_simulation.advance(_balance.trader_quay_time + 1.0)
	assert_array(ship.hold).is_empty()
	assert_int(_score(LEARNED_ID)).is_equal(before)


func test_a_company_ship_is_attacked_like_a_merchant_ship() -> void:
	_fill_with_furs(LEARNED_ID)
	_learn(&"company_ship")
	_simulation.advance(1.0)
	var ship: Ship = _company_ship()
	ship.position = Vector2(0, 500)
	ship.trade_port_id = 0
	ship.hold.assign([Goods.FURS, Goods.FURS])
	ship.hull = 1.0
	var pirate: Ship = _add_ship(PIRATE_ID, ship.position + Vector2(5, 0), ShipClass.FRIGATE)
	# Son adversaire voit un navire marchand comme un autre.
	var seen: Ship = PlayerView.from_dict(
		_simulation.view_for(PIRATE_ID).to_dict()
	).ships[ship.id]
	assert_bool(seen.is_trader).is_true()
	assert_bool(seen.is_company).is_false()
	var before: int = _score(PIRATE_ID)
	assert_str(_submit(
		PIRATE_ID, BoardingSystem.board_order([pirate.id], ship.id)
	)).is_empty()
	_time_until(func() -> bool: return ship.owner_id == PIRATE_ID)
	assert_bool(ship.is_trader or ship.is_company).is_false()
	assert_int(_score(PIRATE_ID) - before).is_equal(
		_balance.boarding_points + 2 * _balance.stolen_cargo_points
	)


func test_a_company_ship_turns_back_when_its_port_is_taken() -> void:
	var port: Port = _fill_with_furs(LEARNED_ID)
	_learn(&"company_ship")
	_simulation.advance(1.0)
	var ship: Ship = _company_ship()
	_state.transfer_port(port, PIRATE_ID)
	_simulation.advance(1.0)
	assert_int(ship.trade_port_id).is_equal(0)
	assert_array(ship.hold).is_empty()


func test_a_royal_charter_pays_commissions_better() -> void:
	_learn(&"royal_charter")
	for player_id: int in BOTH:
		var port: Port = _port(player_id)
		port.stockpile[Goods.WOOD] = 20
		_state.map.deposits.append(Deposit.create(Goods.FURS, port.position + Vector2(0, 40)))
		port.harvestable.append(Goods.FURS)
		port.opened.append(Goods.FURS)
		port.add_building(Building.TRADING_POST, port.position + Vector2(15, 0))
	_simulation.advance(0.1)
	for player_id: int in BOTH:
		var commission: Commission = _port(player_id).commission
		assert_int(commission.gold - commission.count).is_equal(
			_balance.trading_post_profit[0] + (2 if player_id == LEARNED_ID else 0)
		)


## Donne cette compétence au joueur 1, par l'ordre normal, et ouvre d'abord son étage.
func _learn(skill_id: StringName) -> void:
	var skill: Skill = Balance.skill_list[skill_id]
	var player: Player = _state.players[LEARNED_ID]
	player.specialty = skill.specialties[0]
	player.skill_points = 10
	if skill.stage > 0:
		var needed: int = _balance.skill_stage_needs[skill.stage]
		_balance.skill_stage_needs[skill.stage] = 0
		assert_str(_submit(LEARNED_ID, SkillSystem.learn_order(skill))).is_empty()
		_balance.skill_stage_needs[skill.stage] = needed
	else:
		assert_str(_submit(LEARNED_ID, SkillSystem.learn_order(skill))).is_empty()


func _add_ship(player_id: int, place: Vector2, ship_class: int) -> Ship:
	return _state.add_ship(player_id, place, 0.0, ship_class)


## Remplit ce port de fourrures, jusqu'à sa limite.
func _fill_with_furs(player_id: int) -> Port:
	var port: Port = _port(player_id)
	port.stockpile = {Goods.FURS: port.stockpile_limit(_balance)}
	return port


func _company_ship() -> Ship:
	for ship: Ship in _state.ships.values():
		if ship.is_company:
			return ship
	return null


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


func _total(port: Port) -> int:
	var total: int = 0
	for goods: int in Goods.ALL:
		total += port.stock_of(goods)
	return total
