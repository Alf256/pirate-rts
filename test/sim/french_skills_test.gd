extends GdUnitTestSuite
## Compétences propres aux Français : Marine royale, Corsaire et Négociants. Les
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

func test_three_ships_close_together_reload_faster() -> void:
	TestBalance.sure_shots(_balance)
	_learn(&"battle_line")
	for count: int in [2, 3]:
		var reload: Array[float] = []
		for player_id: int in BOTH:
			var shooter: Ship = _duel(player_id)[0]
			for rank: int in range(1, count):
				_add_ship(player_id, shooter.position + Vector2(-15.0 * rank, 0), ShipClass.FRIGATE)
			_simulation.advance(Simulation.STEP)
			reload.append(maxf(shooter.larboard_reload, shooter.starboard_reload))
		assert_float(reload[1] / reload[0]).is_equal_approx(1.2 if count == 3 else 1.0, 0.02)
		_state.ships.clear()


func test_unarmed_or_distant_ships_do_not_form_a_line() -> void:
	_learn(&"battle_line")
	var ship: Ship = _add_ship(LEARNED_ID, FIELDS[LEARNED_ID], ShipClass.FRIGATE)
	var near: Ship = _add_ship(LEARNED_ID, ship.position + Vector2(20, 0), ShipClass.FRIGATE)
	var third: Ship = _add_ship(LEARNED_ID, ship.position + Vector2(-20, 0), ShipClass.FRIGATE)
	assert_bool(BattleLine.is_formed(_balance, _state.ships, ship)).is_true()
	third.guns.clear()
	assert_bool(BattleLine.is_formed(_balance, _state.ships, ship)).is_false()
	third.guns = near.guns.duplicate()
	third.position = ship.position + Vector2(-_balance.battle_line_distance - 1.0, 0)
	assert_bool(BattleLine.is_formed(_balance, _state.ships, ship)).is_false()


func test_a_ship_mends_itself_out_of_combat_up_to_half_its_hull() -> void:
	_learn(&"ship_carpenters")
	var ships: Array[Ship] = []
	for player_id: int in BOTH:
		var ship: Ship = _add_ship(player_id, FIELDS[player_id], ShipClass.FRIGATE)
		ship.hull = 10.0
		ships.append(ship)
	ships[0].take_shot(1.0, 0)
	_simulation.advance(_balance.ship_carpenters_wait - 1.0)
	assert_float(ships[0].hull).is_equal_approx(9.0, 0.01)
	_simulation.advance(6.0)
	assert_float(ships[0].hull).is_between(13.0, 15.0)
	# Un coup reçu arrête tout.
	ships[0].take_shot(1.0, 0)
	var hurt: float = ships[0].hull
	_simulation.advance(5.0)
	assert_float(ships[0].hull).is_equal_approx(hurt, 0.01)
	_simulation.advance(_balance.max_hull)
	assert_float(ships[0].hull).is_equal_approx(_balance.max_hull_of(ships[0]) / 2.0, 0.01)
	assert_float(ships[1].hull).is_equal_approx(10.0, 0.01)


func test_the_first_broadside_after_a_silence_counts_double() -> void:
	TestBalance.sure_shots(_balance)
	_learn(&"first_broadside")
	for quiet: float in [29.0, 30.0]:
		var damage: Array[float] = []
		for player_id: int in BOTH:
			var pair: Array[Ship] = _duel(player_id)
			pair[0].quiet_time = quiet
			var before: float = pair[1].hull
			_simulation.advance(Simulation.STEP)
			damage.append(before - pair[1].hull)
			if player_id == LEARNED_ID and quiet >= 30.0:
				# La deuxième est ordinaire.
				before = pair[1].hull
				_time_until(func() -> bool: return pair[1].hull < before)
				assert_float((damage[0]) / (before - pair[1].hull)).is_equal_approx(2.0, 0.01)
			_state.ships.clear()
		assert_float(damage[1]).is_greater(0.0)
		if quiet < 29.5:
			assert_float(damage[0] / damage[1]).is_equal_approx(1.0, 0.01)
		else:
			assert_float(damage[0] / damage[1]).is_equal_approx(2.0, 0.01)


func test_only_chain_shot_tears_the_rigging() -> void:
	TestBalance.sure_shots(_balance)
	_learn(&"rigging_shot")
	for ammo: int in [Ammo.ROUND_SHOT, Ammo.CHAIN_SHOT]:
		var slow: Array[bool] = []
		for player_id: int in BOTH:
			var pair: Array[Ship] = _duel(player_id)
			pair[0].shots = {ammo: 100}
			_simulation.advance(Simulation.STEP)
			slow.append(pair[1].rigging_time_left > 0.0)
			_state.ships.clear()
		assert_array(slow).is_equal([ammo == Ammo.CHAIN_SHOT, false])


func test_a_torn_rigging_slows_the_ship_for_a_while() -> void:
	var ships: Array[Ship] = []
	for player_id: int in BOTH:
		var ship: Ship = _add_ship(player_id, FIELDS[player_id], ShipClass.FRIGATE)
		_submit(player_id, MovementSystem.move_order([ship.id], ship.position + Vector2(300, 0)))
		ships.append(ship)
	ships[0].rigging_loss = 0.3
	ships[0].rigging_time_left = 5.0
	_simulation.advance(4.0)
	assert_float(
		ships[0].position.distance_to(FIELDS[1]) / ships[1].position.distance_to(FIELDS[2])
	).is_equal_approx(0.7, 0.02)
	_simulation.advance(2.0)
	assert_float(ships[0].rigging_time_left).is_equal(0.0)
	# Son propriétaire seul l'apprend.
	ships[0].rigging_time_left = 5.0
	assert_float(Ship.from_dict(ships[0].to_dict(true)).rigging_time_left).is_equal(5.0)
	assert_float(Ship.from_dict(ships[0].to_dict(false)).rigging_time_left).is_equal(0.0)


func test_a_lost_ship_fights_ten_more_seconds() -> void:
	TestBalance.sure_shots(_balance)
	_learn(&"last_stand")
	for player_id: int in BOTH:
		var pair: Array[Ship] = _duel(player_id)
		pair[0].take_shot(9999.0, pair[1].id)
		_simulation.advance(Simulation.STEP)
		if player_id == OTHER_ID:
			assert_bool(_state.ships.has(pair[0].id)).is_false()
			continue
		assert_bool(_state.ships.has(pair[0].id)).is_true()
		assert_bool(BroadsideSystem.can_be_hit(_state, PIRATE_ID, pair[0])).is_false()
		assert_bool(BoardingSystem.is_boardable(_balance, pair[0])).is_false()
		assert_float(Ship.from_dict(pair[0].to_dict(false)).last_stand).is_greater(0.0)
		var before: float = pair[1].hull
		_simulation.advance(9.0)
		assert_bool(_state.ships.has(pair[0].id)).is_true()
		assert_float(pair[1].hull).is_less(before)
		var experience: int = pair[1].experience
		_simulation.advance(1.5)
		assert_bool(_state.ships.has(pair[0].id)).is_false()
		# Celui qui l'a perdu y gagne comme d'habitude.
		assert_int(pair[1].experience).is_equal(experience + 1)


func test_a_lost_flagship_still_becomes_a_raft() -> void:
	_learn(&"last_stand")
	var ship: Ship = _add_ship(LEARNED_ID, FIELDS[LEARNED_ID], ShipClass.NONE)
	ship.is_flagship = true
	ship.take_shot(9999.0, 0)
	_simulation.advance(5.0)
	assert_bool(ship.is_raft).is_false()
	_simulation.advance(6.0)
	assert_bool(ship.is_raft).is_true()


func test_the_arsenal_and_the_school_need_their_skill() -> void:
	var offered: Array[int] = Building.of_player(_balance, LEARNED_ID, Faction.FRENCH)
	assert_array(offered).not_contains([Building.ROYAL_ARSENAL])
	assert_bool(FarmExtension.is_unlocked(_balance, LEARNED_ID, FarmExtension.SCHOOL)).is_false()
	assert_str(_submit(LEARNED_ID, BuildingSystem.build_order(
		_port(LEARNED_ID).id, Building.ROYAL_ARSENAL, Vector2.ZERO
	))).contains("Arsenal royal")
	_learn(&"royal_arsenal")
	_learn(&"school")
	assert_array(Building.of_player(_balance, LEARNED_ID, Faction.FRENCH)).contains(
		[Building.ROYAL_ARSENAL]
	)
	assert_bool(FarmExtension.is_unlocked(_balance, LEARNED_ID, FarmExtension.SCHOOL)).is_true()
	# Un autre camp ne le bâtit pas pour autant.
	_balance.skills[PIRATE_ID] = [&"royal_arsenal"]
	assert_array(Building.of_player(_balance, PIRATE_ID, Faction.PIRATE)).not_contains(
		[Building.ROYAL_ARSENAL]
	)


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


func test_prize_share() -> void:
	_learn(&"letter_of_marque")
	_state.players[OTHER_ID].skills.assign([&"letter_of_marque"])
	_learn(&"boarding_hooks")
	_learn(&"prize_share")
	var points: Array[int] = []
	for player_id: int in BOTH:
		var raider: Ship = _add_ship(player_id, FIELDS[player_id], ShipClass.FRIGATE)
		var target: Ship = _add_ship(
			PIRATE_ID, raider.position + Vector2(5, 0), ShipClass.FRIGATE
		)
		target.hull = 1.0
		var before: int = _score(player_id)
		_submit(player_id, BoardingSystem.board_order([raider.id], target.id))
		_time_until(func() -> bool: return target.owner_id == player_id)
		points.append(_score(player_id) - before)
	assert_int(points[0] - points[1]).is_equal(25)


# Négociants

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


func test_the_fur_house_and_the_indigo_works_need_their_skill() -> void:
	for skill_id: StringName in [&"fur_house", &"indigo_works"]:
		assert_bool(_is_unlocked(skill_id)).is_false()
		_learn(skill_id)
		assert_bool(_is_unlocked(skill_id)).is_true()


func test_two_loaded_ships_sail_faster_together() -> void:
	_learn(&"convoys")
	var ships: Array[Ship] = []
	for player_id: int in BOTH:
		for rank: int in 2:
			var ship: Ship = _add_ship(
				player_id, FIELDS[player_id] + Vector2(0, 15.0 * rank), ShipClass.FRIGATE
			)
			ship.hold.append(Goods.FURS)
			ships.append(ship)
	assert_float(MerchantConvoy.speed_factor(_state, ships[0])).is_equal(1.2)
	assert_float(MerchantConvoy.speed_factor(_state, ships[2])).is_equal(1.0)
	for ship: Ship in ships:
		_simulation.submit(ship.owner_id, MovementSystem.move_order([ship.id], ship.position + Vector2(0, 300)))
	var starts: Array[Vector2] = [ships[0].position, ships[2].position]
	_simulation.advance(20.0)
	assert_float(ships[0].position.distance_to(starts[0])).is_greater(
		ships[2].position.distance_to(starts[1]) * 1.1
	)
	# Vide ou trop loin, l'autre navire ne compte plus.
	ships[1].hold.clear()
	assert_float(MerchantConvoy.speed_factor(_state, ships[0])).is_equal(1.0)
	ships[1].hold.append(Goods.FURS)
	ships[1].position = ships[0].position + Vector2(0, _balance.convoy_distance + 1.0)
	assert_float(MerchantConvoy.speed_factor(_state, ships[0])).is_equal(1.0)


func test_an_insured_cargo_comes_back_to_the_nearest_colony() -> void:
	_learn(&"insurance")
	var far: Port = _state.add_port(LEARNED_ID, Vector2(0, -900))
	for player_id: int in BOTH:
		var port: Port = _port(player_id)
		port.stockpile[Goods.FURS] = _balance.stockpile_limit(1)
		var ship: Ship = _add_ship(player_id, FIELDS[player_id], ShipClass.FRIGATE)
		ship.hold.assign([Goods.FURS, Goods.FURS])
		ship.hull = 0.0
	_simulation.advance(Simulation.STEP)
	assert_int(_port(LEARNED_ID).stock_of(Goods.FURS)).is_equal(_balance.stockpile_limit(1) + 2)
	assert_int(_port(OTHER_ID).stock_of(Goods.FURS)).is_equal(_balance.stockpile_limit(1))
	assert_int(far.stock_of(Goods.FURS)).is_equal(0)


func test_the_player_chooses_between_two_commissions() -> void:
	_learn(&"choice_of_orders")
	for player_id: int in BOTH:
		var port: Port = _port(player_id)
		port.stockpile[Goods.WOOD] = 20
		port.stockpile[Goods.FURS] = 20
		_state.map.deposits.append(Deposit.create(Goods.FURS, port.position + Vector2(0, 40)))
		port.harvestable.append(Goods.FURS)
		port.opened.append(Goods.FURS)
		port.add_building(Building.TRADING_POST, port.position + Vector2(15, 0))
	_simulation.advance(0.1)
	assert_object(_port(OTHER_ID).other_commission).is_null()
	var port: Port = _port(LEARNED_ID)
	var other: Commission = port.other_commission
	assert_int(other.goods).is_not_equal(port.commission.goods)
	# Un adversaire ne voit ni l'une ni l'autre.
	assert_object(_simulation.view_for(OTHER_ID).ports[port.id].other_commission).is_null()
	assert_object(PlayerView.from_dict(
		_simulation.view_for(LEARNED_ID).to_dict()
	).ports[port.id].other_commission).is_not_null()
	assert_str(_submit(
		LEARNED_ID, TradingPostSystem.accept_order(port.id, Goods.GOLD)
	)).contains("plus proposée")
	var before: int = port.stock_of(other.goods)
	assert_str(_submit(
		LEARNED_ID, TradingPostSystem.accept_order(port.id, other.goods)
	)).is_empty()
	assert_object(port.commission).is_same(other)
	assert_bool(port.commission.is_accepted()).is_true()
	assert_object(port.other_commission).is_null()
	assert_int(before - port.stock_of(other.goods)).is_equal(other.count)


func test_works_start_on_credit_with_half_of_the_price() -> void:
	_learn(&"credit")
	# 3 bois et 2 pierres : la moitié fait 3 cargaisons.
	var price: Dictionary[int, int] = _balance.building_cost(Building.TOWER)
	var half: int = ceili(Cost.units(price) / 2.0)
	for player_id: int in BOTH:
		_port(player_id).stockpile = {Goods.STONE: 0, Goods.WOOD: half - 1}
		assert_str(_build_tower(player_id)).is_not_empty()
	var needed: Dictionary[int, int] = {}
	var left: int = half
	for goods: int in price:
		needed[goods] = mini(price[goods], left)
		left -= needed[goods]
	for player_id: int in BOTH:
		_port(player_id).stockpile = needed.duplicate()
	assert_str(_build_tower(OTHER_ID)).is_not_empty()
	assert_str(_build_tower(LEARNED_ID)).is_empty()
	var port: Port = _port(LEARNED_ID)
	var site: Worksite = _state.worksites_of(port)[0]
	assert_int(Cost.units(site.owed)).is_equal(Cost.units(price) - half)
	for goods: int in needed:
		assert_int(port.stock_of(goods)).is_equal(0)
	# Sans le reste, l'ouvrage attend ; dès que le port l'a, il le paie et finit.
	_simulation.advance(LONGEST_WAIT)
	assert_bool(port.has_building(Building.TOWER)).is_false()
	for goods: int in price:
		port.stockpile[goods] = 10
	_simulation.advance(Simulation.STEP * 2.0)
	assert_dict(site.owed).is_empty()
	assert_int(_stock(port, price)).is_equal(10 * price.size() - (Cost.units(price) - half))
	_time_until(func() -> bool: return port.has_building(Building.TOWER))


func test_the_third_export_of_the_same_goods_in_a_row_earns_more() -> void:
	_learn(&"monopoly")
	var plain: int = UniqueBuilding.export_points(_state, LEARNED_ID, Goods.FURS)
	for player_id: int in BOTH:
		var more: int = roundi(plain * 1.3) if player_id == LEARNED_ID else plain
		assert_array([
			_export(player_id, [Goods.FURS]), _export(player_id, [Goods.FURS]),
			_export(player_id, [Goods.FURS]), _export(player_id, [Goods.FURS]),
		]).is_equal([plain, plain, more, more])
	# Un voyage mêlé rompt la série.
	_export(LEARNED_ID, [Goods.FURS, Goods.SPICES])
	assert_int(_export(LEARNED_ID, [Goods.FURS])).is_equal(plain)


## Envoie ce chargement en Europe et rend les points gagnés.
func _export(player_id: int, hold: Array[int]) -> int:
	var before: int = _score(player_id)
	var ship: Ship = _add_ship(
		player_id, VoyageSystem.europe_edge_point(_state, FIELDS[player_id].y), ShipClass.FRIGATE
	)
	ship.hold.assign(hold)
	_time_until(func() -> bool: return ship.id not in _state.ships)
	return _score(player_id) - before


func _build_tower(player_id: int) -> String:
	var port: Port = _port(player_id)
	return _submit(player_id, BuildingSystem.build_order(
		port.id, Building.TOWER, port.position + Vector2(15, 0)
	))


func _stock(port: Port, price: Dictionary[int, int]) -> int:
	var total: int = 0
	for goods: int in price:
		total += port.stock_of(goods)
	return total


func _is_unlocked(skill_id: StringName) -> bool:
	return (
		Building.FUR_HOUSE in Building.of_player(_balance, LEARNED_ID, Faction.FRENCH)
		if skill_id == &"fur_house"
		else FarmExtension.is_unlocked(_balance, LEARNED_ID, FarmExtension.INDIGO_WORKS)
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


## Une frégate de ce joueur et un galion pirate au milieu de son flanc, qui ne tire pas.
func _duel(player_id: int) -> Array[Ship]:
	var shooter: Ship = _add_ship(player_id, FIELDS[player_id], ShipClass.FRIGATE)
	var target: Ship = _add_ship(
		PIRATE_ID, shooter.position + shooter.larboard() * 20.0, ShipClass.GALLEON
	)
	target.fire_stance = FireStance.HOLD
	return [shooter, target]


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
