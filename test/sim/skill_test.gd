extends GdUnitTestSuite
## Spécialités et compétences. Les joueurs 1 et 2 sont français et tout pareils ; seul le
## 1 apprend, et chaque test compare les deux. Le 3 est espagnol, loin d'eux.

const LEARNED_ID: int = 1
const OTHER_ID: int = 2
const SPANISH_ID: int = 3
const BOTH: Array[int] = [LEARNED_ID, OTHER_ID]
const PORTS: Array[Vector2] = [Vector2(-600, 0), Vector2(600, 0), Vector2(0, 900)]
const PLACE: Vector2 = Vector2(0, -15)
## Loin de tout port, un terrain par joueur.
const FIELDS: Dictionary[int, Vector2] = {1: Vector2(-600, 500), 2: Vector2(600, 500)}
const PLENTY: int = 20
const LONGEST_WAIT: float = 300.0

var _balance: Balance
var _simulation: Simulation
var _state: Match


func before_test() -> void:
	_balance = TestBalance.same_ships()
	_balance.storm_count = 0
	_balance.wind_effect = 0.0
	_balance.port_cannon_damage = 0.0
	_balance.port_cannon_soldiers_hit = 0.0
	_balance.cart_speed = 1000.0  # Testés à part.
	_start()


# Règles

func test_a_specialty_is_chosen_once_whenever_the_player_wants() -> void:
	assert_int(_player(LEARNED_ID).skill_points).is_equal(3)
	assert_str(_learn(&"fair_wind")).contains("spécialité")
	# Sans avoir choisi, on joue comme d'habitude.
	assert_str(_submit(LEARNED_ID, MovementSystem.move_order(
		[_ship(LEARNED_ID).id], FIELDS[LEARNED_ID]
	))).is_empty()
	_simulation.advance(60.0)
	assert_str(_choose(Skill.Specialty.ROYAL_NAVY)).is_empty()
	assert_str(_choose(Skill.Specialty.PRIVATEERING)).contains("déjà choisie")
	assert_int(_player(LEARNED_ID).specialty).is_equal(Skill.Specialty.ROYAL_NAVY)
	assert_str(_learn(&"trade")).contains("autre spécialité")
	assert_str(_learn(&"treasure_map")).contains("inconnue")
	assert_str(_learn(&"fair_wind")).is_empty()
	assert_int(_player(LEARNED_ID).skill_points).is_equal(2)


func test_each_faction_chooses_among_its_own_three_specialties() -> void:
	var chosen: Array[int] = []
	for faction: int in [Faction.PIRATE, Faction.FRENCH, Faction.SPANISH]:
		var own: Array = Skill.SPECIALTIES[faction]
		assert_array(own).has_size(3)
		for specialty: int in Skill.Specialty.values():
			_start(faction)
			var refusal: String = _choose(specialty)
			if specialty in own:
				assert_str(refusal).is_empty()
				chosen.append(specialty)
			else:
				assert_str(refusal).contains("votre camp")
				assert_int(_player(LEARNED_ID).specialty).is_equal(Skill.Specialty.NONE)
	assert_array(chosen).has_size(9)
	var order: Order = SkillSystem.specialty_order(Skill.Specialty.FAITH)
	order.text = "n'importe quoi"
	assert_str(_submit(LEARNED_ID, order)).contains("votre camp")


func test_a_player_never_spends_points_it_does_not_have() -> void:
	_choose(Skill.Specialty.ROYAL_NAVY)
	_state.players[LEARNED_ID].skill_points = 1
	_learn(&"fair_wind")
	assert_str(_learn(&"carpenters")).is_equal("Il manque 1 point de compétence")
	assert_str(_learn(&"fair_wind")).contains("déjà")
	assert_array(_player(LEARNED_ID).skills).is_equal([&"fair_wind"])
	SkillSystem.award(_state, LEARNED_ID, 1)
	assert_array(_simulation.take_events(LEARNED_ID).map(
		func(event: MatchEvent) -> StringName: return event.type
	)).contains([SkillSystem.POINTS_EARNED])
	assert_str(_learn(&"carpenters")).is_empty()
	assert_int(_player(LEARNED_ID).skill_points).is_equal(0)


func test_no_stage_can_be_skipped() -> void:
	for faction: int in Skill.SPECIALTIES:
		for specialty: int in Skill.SPECIALTIES[faction]:
			_start(faction)
			_state.players[LEARNED_ID].skill_points = 10
			_choose(specialty)
			var stages: Array[Array] = _stages_of(specialty)
			for skill_id: StringName in stages[1] + stages[2]:
				assert_str(_learn(skill_id)).contains("Il faut d'abord")
			assert_str(_learn(stages[0][1])).is_empty()
			assert_str(_learn(stages[1][0])).is_empty()
			assert_str(_learn(stages[2][0])).is_equal(
				"Il faut d'abord 2 compétences de l'étage précédent"
			)
			assert_str(_learn(stages[1][2])).is_empty()
			assert_int(_player(LEARNED_ID).skill_points).is_equal(10 - 3)
			assert_str(_learn(stages[2][0])).is_empty()
			assert_int(_player(LEARNED_ID).skill_points).is_equal(10 - 3 - 2)


## Une entrée dans la liste suffit : tout le reste s'en déduit.
func test_each_tree_has_eight_skills_and_each_skill_an_effect() -> void:
	for faction: int in Skill.SPECIALTIES:
		for specialty: int in Skill.SPECIALTIES[faction]:
			assert_array(_stages_of(specialty).map(
				func(stage: Array) -> int: return stage.size()
			)).is_equal([3, 3, 2])
	for skill: Skill in Balance.skill_list.values():
		assert_array(skill.specialties).is_not_empty()
		assert_bool(skill.factors.is_empty() != skill.bonuses.is_empty()).is_true()


func test_an_opponent_learns_nothing_about_it() -> void:
	_choose(Skill.Specialty.ROYAL_NAVY)
	_master(&"solid_oak")
	_master(&"admiralty")
	_ship(LEARNED_ID).position = _ship(OTHER_ID).position + Vector2(30, 0)
	var port: Port = _build(LEARNED_ID, Building.HOUSE)
	port.building_damage[0] = 10.0
	var seen: PlayerView = _view(OTHER_ID)
	var player: Player = seen.players[LEARNED_ID]
	assert_int(player.specialty).is_equal(Skill.Specialty.NONE)
	assert_int(player.skill_points).is_equal(0)
	assert_array(player.skills).is_empty()
	assert_int(player.max_ships).is_equal(seen.players[OTHER_ID].max_ships)
	var ship: Ship = seen.ships[_ship(LEARNED_ID).id]
	assert_float(ship.hull).is_equal_approx(_balance.max_hull, 0.01)
	assert_float(seen.balance().max_hull_of(ship)).is_equal_approx(_balance.max_hull, 0.01)
	assert_array(_simulation.take_events(OTHER_ID).filter(
		func(event: MatchEvent) -> bool: return event.type == SkillSystem.POINTS_EARNED
	)).is_empty()


## Une vue suffit à reprendre la partie après une coupure.
func test_everything_is_found_again_after_a_reconnection() -> void:
	_choose(Skill.Specialty.ROYAL_NAVY)
	_master(&"solid_oak")
	_simulation.set_absent(LEARNED_ID, true)
	_simulation.advance(5.0)
	_simulation.set_absent(LEARNED_ID, false)
	var view: PlayerView = _view(LEARNED_ID)
	var player: Player = view.players[LEARNED_ID]
	assert_int(player.specialty).is_equal(Skill.Specialty.ROYAL_NAVY)
	assert_array(player.skills).is_equal(_state.players[LEARNED_ID].skills)
	assert_int(player.skill_points).is_equal(_state.players[LEARNED_ID].skill_points)
	# Le jeu calcule les mêmes valeurs que l'hôte.
	assert_float(view.balance().max_hull_of(view.own_ships()[0])).is_equal_approx(
		_ship(LEARNED_ID).hull, 0.01
	)


func test_a_trial_match_starts_with_the_same_points() -> void:
	_balance = Balance.trial()
	_start()
	assert_int(_player(LEARNED_ID).skill_points).is_equal(3)


# À terre

func test_forced_march() -> void:
	_master(&"forced_march")
	for player_id: int in BOTH:
		var unit: Soldiers = _state.add_soldiers(player_id, FIELDS[player_id])
		_submit(player_id, SoldiersSystem.move_order(unit.id, unit.position + Vector2(90, 0)))
	_simulation.advance(5.0)
	assert_float(_walked(LEARNED_ID) / _walked(OTHER_ID)).is_equal_approx(1.15, 0.02)


func test_steady_pay() -> void:
	_master(&"steady_pay")
	for player_id: int in BOTH:
		_build(player_id, Building.MUSKETEERS_HALL)
		var unit: Soldiers = _recruit(player_id)
		unit.count = 1
		_submit(player_id, LandCombatSystem.refill_order(unit.id))
	_simulation.advance(_balance.soldiers_refill_time * 3.2)
	assert_int(_unit(OTHER_ID).count).is_equal(1 + 3)
	assert_int(_unit(LEARNED_ID).count).is_equal(1 + 4)


func test_ramparts() -> void:
	_master(&"ramparts")
	assert_float(_time_to_destroy(LEARNED_ID) / _time_to_destroy(OTHER_ID)).is_equal_approx(
		1.25, 0.1
	)


## Un port pris garde la même part de dégâts, sans la solidité de son ancien joueur.
func test_a_captured_building_loses_the_ramparts() -> void:
	_master(&"ramparts")
	var port: Port = _build(LEARNED_ID, Building.HOUSE)
	port.building_damage[0] = _balance.building_solidity(LEARNED_ID, 1) * 0.9
	_state.transfer_port(port, SPANISH_ID)
	assert_float(port.damage_of(0)).is_equal_approx(
		_balance.building_solidity(SPANISH_ID, 1) * 0.9, 0.01
	)


func test_volley_fire() -> void:
	_master(&"volley_fire")
	var damage: Array[float] = []
	for player_id: int in BOTH:
		var port: Port = _build(SPANISH_ID, Building.HOUSE)
		var unit: Soldiers = _state.add_soldiers(player_id, port.position + PLACE * 2.0)
		_submit(player_id, LandCombatSystem.attack_order(unit.id, port.position + PLACE))
		_simulation.advance(5.0)
		damage.append(port.damage_of(0))
		_state.soldiers.clear()
	assert_float(damage[0] / damage[1]).is_equal_approx(1.15, 0.01)


func test_veterans() -> void:
	_master(&"veterans")
	for player_id: int in BOTH:
		_build(player_id, Building.MUSKETEERS_HALL)
	assert_int(_recruit(LEARNED_ID).level).is_equal(2)
	assert_int(_recruit(OTHER_ID).level).is_equal(1)


func test_siege() -> void:
	_master(&"siege")
	var port: Port = _port(SPANISH_ID)
	_state.add_soldiers(LEARNED_ID, port.position + Vector2(0, 20))
	_simulation.advance(_balance.port_capture_time / 1.4 - 1.0)
	assert_int(port.owner_id).is_equal(SPANISH_ID)
	_simulation.advance(1.5)
	assert_int(port.owner_id).is_equal(LEARNED_ID)


func test_grand_army() -> void:
	_master(&"grand_army")
	for player_id: int in BOTH:
		var port: Port = _build(player_id, Building.MUSKETEERS_HALL)
		for _unit_index: int in _balance.max_soldiers:
			_state.add_soldiers(player_id, FIELDS[player_id])
		var refusal: String = _submit(player_id, SoldiersSystem.recruit_order(port.id))
		if player_id == LEARNED_ID:
			assert_str(refusal).is_empty()
		else:
			assert_str(refusal).contains("au maximum")


func test_elite() -> void:
	_master(&"elite")
	for player_id: int in BOTH:
		var port: Port = _build(player_id, Building.MUSKETEERS_HALL)
		var refusal: String = _submit(player_id, SoldiersSystem.recruit_special_order(port.id))
		if player_id == LEARNED_ID:
			assert_str(refusal).is_empty()
		else:
			assert_str(refusal).contains("niveau 2")


# En mer

func test_fair_wind() -> void:
	_master(&"fair_wind")
	for player_id: int in BOTH:
		_ship(player_id).position = FIELDS[player_id]
		_submit(player_id, MovementSystem.move_order(
			[_ship(player_id).id], FIELDS[player_id] + Vector2(300, 0)
		))
	_simulation.advance(10.0)
	assert_float(
		_ship(LEARNED_ID).position.distance_to(FIELDS[LEARNED_ID])
		/ _ship(OTHER_ID).position.distance_to(FIELDS[OTHER_ID])
	).is_equal_approx(1.08, 0.01)


func test_carpenters() -> void:
	_master(&"carpenters")
	for player_id: int in BOTH:
		var ship: Ship = _ship(player_id)
		ship.position = _port(player_id).position + Vector2(20, 0)
		ship.hull -= 75.0
		_submit(player_id, RepairSystem.repair_order([ship.id]))
	_simulation.advance(75.0 / _balance.paid_repair_per_second + 1.0)
	assert_int(_port(LEARNED_ID).stock_of(Goods.WOOD)).is_equal(PLENTY - 1)
	assert_int(_port(OTHER_ID).stock_of(Goods.WOOD)).is_equal(PLENTY - 2)
	for player_id: int in BOTH:
		assert_float(_ship(player_id).hull).is_equal(_balance.max_hull)


func test_dry_docks() -> void:
	_master(&"dry_docks")
	for player_id: int in BOTH:
		assert_str(
			_submit(player_id, ConstructionSystem.build_order(_port(player_id).id))
		).is_empty()
	var before: int = _state.fleet_size(OTHER_ID)
	_simulation.advance(_balance.ship_build_time / 1.25 + 1.0)
	assert_int(_state.fleet_size(LEARNED_ID)).is_equal(before + 1)
	assert_int(_state.fleet_size(OTHER_ID)).is_equal(before)


func test_gunners() -> void:
	_master(&"gunners")
	for is_long: bool in [false, true]:
		var waits: Array[float] = []
		for player_id: int in BOTH:
			var ship: Ship = _ship(player_id)
			var fire: Callable = func() -> String:
				if not is_long:
					return _submit(player_id, WideShotSystem.wide_shot_order(
						[ship.id], ship.position + ship.larboard() * 50.0
					))
				var refusal: String = _submit(player_id, LongShotSystem.charge_order([ship.id]))
				if refusal.is_empty():
					_submit(player_id, LongShotSystem.fire_order(
						[ship.id], ship.position + Vector2(50, 0)
					))
				return refusal
			assert_str(fire.call()).is_empty()
			waits.append(_time_until(func() -> bool: return fire.call().is_empty()))
		assert_float(waits[1] / waits[0]).is_equal_approx(1.15, 0.03)


func test_solid_oak() -> void:
	var damaged: Ship = _state.add_ship(LEARNED_ID, FIELDS[LEARNED_ID])
	damaged.hull *= 0.5
	_master(&"solid_oak")
	assert_float(_ship(LEARNED_ID).hull).is_equal_approx(_balance.max_hull * 1.15, 0.01)
	assert_float(damaged.hull).is_equal_approx(_balance.max_hull * 1.15 * 0.5, 0.01)
	assert_float(_state.add_ship(LEARNED_ID, Vector2.ZERO).hull).is_equal_approx(
		_balance.max_hull * 1.15, 0.01
	)
	assert_float(_ship(OTHER_ID).hull).is_equal(_balance.max_hull)


func test_handling() -> void:
	_master(&"handling")
	var waits: Array[float] = []
	for player_id: int in BOTH:
		var use: Order = AbilitySystem.use_order([_ship(player_id).id])
		assert_str(_submit(player_id, use)).is_empty()
		waits.append(_time_until(func() -> bool: return _submit(player_id, use).is_empty()))
	assert_float(waits[1] / waits[0]).is_equal_approx(2.0, 0.05)


func test_admiralty() -> void:
	_master(&"admiralty")
	assert_int(_player(LEARNED_ID).max_ships).is_equal(_player(OTHER_ID).max_ships + 1)
	# Un palier gagné ne reprend pas cette place.
	for player_id: int in BOTH:
		_state.add_score(player_id, _balance.tiers[-1].score)
	assert_int(_player(LEARNED_ID).max_ships).is_equal(_balance.tiers[-1].max_ships + 1)


func test_spyglass() -> void:
	_master(&"spyglass")
	var mine: Ship = _ship(LEARNED_ID)
	var other: Ship = _ship(OTHER_ID)
	mine.position = Vector2.ZERO
	other.position = Vector2(_balance.ship_vision * 1.25, 0)
	assert_bool(_view(LEARNED_ID).ships.has(other.id)).is_true()
	assert_bool(_view(OTHER_ID).ships.has(mine.id)).is_false()


# Au port

func test_good_harvests() -> void:
	_master(&"good_harvests")
	var times: Array[float] = []
	for player_id: int in BOTH:
		var port: Port = _port(player_id)
		port.stockpile.clear()
		# Au même début de travail pour les deux.
		_state.farm_carts.clear()
		times.append(_time_until(func() -> bool: return port.stock_of(Goods.GOLD) > 0))
	assert_float(times[1] / times[0]).is_equal_approx(1.15, 0.02)


func test_full_stores() -> void:
	_master(&"full_stores")
	_balance.harvest_time = 5.0
	for player_id: int in BOTH:
		var port: Port = _port(player_id)
		port.stockpile.clear()
	_simulation.advance(120.0)
	assert_int(_port(OTHER_ID).stock_of(Goods.GOLD)).is_equal(_balance.stockpile_limit(1))
	assert_int(_port(LEARNED_ID).stock_of(Goods.GOLD)).is_equal(_balance.stockpile_limit(1) + 1)


func test_good_roads() -> void:
	_balance = Balance.new()
	_start()
	_master(&"good_roads")
	for player_id: int in BOTH:
		var port: Port = _port(player_id)
		port.add_building(Building.DISTILLERY, port.position + Vector2(0, -40))
	_simulation.advance(2.0)
	var walked: Dictionary[int, float] = {}
	for porters: Porters in _state.porters.values():
		walked[porters.owner_id] = porters.walked
	assert_float(walked[LEARNED_ID] / walked[OTHER_ID]).is_equal_approx(1.4, 0.05)


func test_workshops() -> void:
	_master(&"workshops")
	for player_id: int in BOTH:
		_build(player_id, Building.DISTILLERY).stockpile[Goods.RUM] = 0
	_simulation.advance(_balance.refining_time[0] / 1.25 + 0.5)
	assert_int(_port(LEARNED_ID).stock_of(Goods.RUM)).is_equal(1)
	assert_int(_port(OTHER_ID).stock_of(Goods.RUM)).is_equal(0)


func test_trade() -> void:
	_master(&"trade")
	for player_id: int in BOTH:
		var port: Port = _build(player_id, Building.TRADING_POST)
		_simulation.advance(0.1)
		assert_str(_submit(player_id, TradingPostSystem.decline_order(port.id))).is_empty()
	_simulation.advance(_balance.commission_delay / 2.0 + 0.5)
	assert_object(_port(LEARNED_ID).commission).is_not_null()
	assert_object(_port(OTHER_ID).commission).is_null()


func test_foremen() -> void:
	_master(&"foremen")
	for player_id: int in BOTH:
		var port: Port = _port(player_id)
		assert_str(_submit(player_id, BuildingSystem.build_order(
			port.id, Building.TOWER, port.position + PLACE
		))).is_empty()
	_time_until(func() -> bool: return _port(LEARNED_ID).has_building(Building.TOWER))
	assert_bool(_port(OTHER_ID).has_building(Building.TOWER)).is_false()
	# Autant de chemin pour les deux ; seul le travail est plus court.
	assert_float(
		_time_until(func() -> bool: return _port(OTHER_ID).has_building(Building.TOWER))
	).is_equal_approx(_balance.building_time * (1.0 - 1.0 / 1.3), 0.5)


func test_thriving_colony() -> void:
	_master(&"thriving_colony")
	var founded: Port = _state.add_port(LEARNED_ID, FIELDS[LEARNED_ID])
	_simulation.advance(0.1)
	assert_array(_state.site_carts_of(_port(LEARNED_ID))).has_size(_balance.site_carts[0] + 1)
	assert_array(_state.site_carts_of(founded)).has_size(_balance.site_carts[0] + 1)
	assert_array(_state.site_carts_of(_port(OTHER_ID))).has_size(_balance.site_carts[0])


func test_good_deals() -> void:
	_master(&"good_deals")
	for player_id: int in BOTH:
		assert_int(_points_for(player_id, _export)).is_equal(
			_balance.export_points + (10 if player_id == LEARNED_ID else 0)
		)
		assert_int(_points_for(player_id, _fulfil)).is_equal(
			_balance.commission_points + _balance.commission_extra_points  # Trois cargaisons.
			+ (10 if player_id == LEARNED_ID else 0)
		)
	# Seuls les pirates abordent.
	_start(Faction.PIRATE)
	_master(&"good_deals")
	for player_id: int in BOTH:
		assert_int(_points_for(player_id, _board)).is_equal(
			_balance.boarding_points + (10 if player_id == LEARNED_ID else 0)
		)


func _start(faction: int = Faction.FRENCH) -> void:
	var ships: Array[Vector2] = []
	for port: Vector2 in PORTS:
		ships.append(port + Vector2(-60, 0))
	_simulation = TestFleet.without_flagships(Simulation.new(MatchConfig.create(
		[faction, faction, Faction.SPANISH], ships, 5000,
		TestMaps.open_sea_with([], PORTS), PORTS
	), _balance))
	_state = _simulation._state
	for port: Port in _state.ports.values():
		var place := Vector2(0, 40)
		_state.map.deposits.append(Deposit.create(Goods.GOLD, port.position + place))
		port.harvestable.append(Goods.GOLD)
		port.opened.append(Goods.GOLD)
		_fill(port)


func _choose(specialty: int) -> String:
	return _submit(LEARNED_ID, SkillSystem.specialty_order(specialty))


func _learn(skill_id: StringName) -> String:
	var order: Order = Order.create(SkillSystem.LEARN)
	order.text = skill_id
	# Comme par le réseau.
	return _submit(LEARNED_ID, Order.from_dict(order.to_dict()))


func _stages_of(specialty: int) -> Array[Array]:
	var stages: Array[Array] = []
	for stage: int in Skill.STAGE_COUNT:
		stages.append(_balance.skills_in(specialty, stage).map(
			func(skill: Skill) -> StringName: return skill.id
		))
	return stages


## Apprend cette compétence et ce qu'il faut avant elle, quel que soit le camp du joueur.
func _master(skill_id: StringName) -> void:
	var skill: Skill = Balance.skill_list[skill_id]
	var player: Player = _state.players[LEARNED_ID]
	player.skill_points += 10
	if player.specialty not in skill.specialties:
		player.specialty = skill.specialties[0]
	var stages: Array[Array] = _stages_of(player.specialty)
	for stage: int in skill.stage:
		for needed: int in _balance.skill_stage_needs[stage + 1]:
			_learn(stages[stage][-1 - needed])
	assert_str(_learn(skill_id)).is_empty()


func _submit(player_id: int, order: Order) -> String:
	return _simulation.submit(player_id, order)


func _fill(port: Port) -> void:
	for goods: int in Goods.ALL:
		port.stockpile[goods] = PLENTY


## Vide le port de ce joueur, puis y pose ce bâtiment et de quoi le servir.
func _build(player_id: int, building: int) -> Port:
	var port: Port = _port(player_id)
	while not port.buildings.is_empty():
		port.remove_building(0)
	port.add_building(building, port.position + PLACE)
	_fill(port)
	return port


func _recruit(player_id: int) -> Soldiers:
	assert_str(_submit(player_id, SoldiersSystem.recruit_order(_port(player_id).id))).is_empty()
	_simulation.advance(1.0)
	return _unit(player_id)


func _time_to_destroy(player_id: int) -> float:
	var port: Port = _build(player_id, Building.HOUSE)
	var unit: Soldiers = _state.add_soldiers(SPANISH_ID, port.position + PLACE * 2.0)
	_submit(SPANISH_ID, LandCombatSystem.attack_order(unit.id, port.position + PLACE))
	var time: float = _time_until(func() -> bool: return port.buildings.is_empty())
	_state.soldiers.erase(unit.id)
	return time


func _points_for(player_id: int, act: Callable) -> int:
	var before: int = _state.players[player_id].score
	act.call(player_id)
	return _state.players[player_id].score - before


func _board(player_id: int) -> void:
	var raider: Ship = _state.add_ship(player_id, FIELDS[player_id])
	var target: Ship = _state.add_ship(SPANISH_ID, FIELDS[player_id] + Vector2(5, 0))
	target.hull = 1.0
	_submit(player_id, BoardingSystem.board_order([raider.id], target.id))
	_simulation.advance(_balance.boarding_time_of(raider) + 1.0)
	_state.ships.erase(raider.id)
	_state.ships.erase(target.id)


func _export(player_id: int) -> void:
	var edge: float = _state.map.bounds.end.x
	var ship: Ship = _state.add_ship(player_id, Vector2(edge - 40.0, FIELDS[player_id].y))
	ship.hold.append(Goods.GOLD)
	_submit(player_id, MovementSystem.move_order([ship.id], Vector2(edge, ship.position.y)))
	_time_until(func() -> bool: return _state.voyages.has(ship.id))
	_state.voyages.erase(ship.id)


## Une commande de trois cargaisons, livrée et chargée.
func _fulfil(player_id: int) -> void:
	var port: Port = _build(player_id, Building.TRADING_POST)
	_simulation.advance(0.1)
	port.commission.goods = Goods.FURS
	port.commission.count = 3
	assert_str(_submit(player_id, TradingPostSystem.accept_order(port.id))).is_empty()
	_state.ships[port.commission.ship_id].position = port.position + Vector2(90, 0)
	var before: int = _state.players[player_id].score
	_time_until(func() -> bool: return _state.players[player_id].score > before)


## Secondes jusqu'à ce que ce soit vrai.
func _time_until(is_done: Callable) -> float:
	var time: float = 0.0
	while time < LONGEST_WAIT and not is_done.call():
		_simulation.advance(Simulation.STEP)
		time += Simulation.STEP
	assert_float(time).is_less(LONGEST_WAIT)
	return time


func _walked(player_id: int) -> float:
	return _unit(player_id).position.distance_to(FIELDS[player_id])


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())


func _player(player_id: int) -> Player:
	return _view(player_id).players[player_id]


func _port(player_id: int) -> Port:
	return _state.ports_of(player_id)[0]


func _ship(player_id: int) -> Ship:
	for ship: Ship in _state.ships.values():
		if ship.owner_id == player_id and not ship.is_trader:
			return ship
	return null


func _unit(player_id: int) -> Soldiers:
	for unit: Soldiers in _state.soldiers.values():
		if unit.owner_id == player_id:
			return unit
	return null
