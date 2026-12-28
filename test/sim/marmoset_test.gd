extends GdUnitTestSuite
## Le dresseur et ses ouistitis voleurs. Le joueur 1 est indigène, le 2 français, le 3 pirate.
## Sans île, on marche partout sauf dans les ports, et les canons d'un port visent vers -y.

const ISLANDER_ID: int = 1
const FRENCH_ID: int = 2
const PIRATE_ID: int = 3
const VILLAGE: Vector2 = Vector2(150, 0)
const FRENCH_PORT: Vector2 = Vector2.ZERO
## Près du port français, hors de vue et hors de l'arc de ses canons.
const HIDEOUT: Vector2 = Vector2(50, 0)

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _port: Port
var _trainer: Soldiers


func before_test() -> void:
	_balance = TestBalance.free_wood()
	_balance.storm_count = 0
	_balance.starting_happiness = 0
	_balance.happiness_time = 100000.0  # Seul le vol en donne ici.
	_balance.port_vision = 30.0
	_balance.port_cannon_range = 0.0  # Testé à part.
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.ISLANDER, Faction.FRENCH, Faction.PIRATE],
		[Vector2(150, -400), Vector2(0, -400), Vector2(-600, -400)],
		1000, SeaMap.open_sea(), [VILLAGE, FRENCH_PORT, Vector2(-600, 0)]
	), _balance)
	_state = _simulation._state
	_port = _state.ports_of(FRENCH_ID)[0]
	_port.stockpile = {Goods.FOOD: 2, Goods.STONE: 5}
	_trainer = _add_trainer(HIDEOUT)
	for player_id: int in _state.players:
		_simulation.take_events(player_id)


func test_a_village_recruits_a_trainer_with_two_marmosets() -> void:
	var village: Port = _state.ports_of(ISLANDER_ID)[0]
	_state.soldiers.clear()
	village.stockpile = {Goods.FOOD: 2}
	village.happiness.points = 9
	var order: Order = SoldiersSystem.recruit_special_order(village.id)
	assert_str(_simulation.submit(ISLANDER_ID, order)).contains("bonheur")
	village.happiness.points = 10
	assert_str(_simulation.submit(ISLANDER_ID, order)).is_empty()
	assert_int(village.happiness.points).is_equal(0)
	assert_int(village.stock_of(Goods.FOOD)).is_equal(0)
	_simulation.advance(0.1)
	var recruit: Soldiers = _state.soldiers.values()[0]
	assert_int(recruit.weapon).is_equal(SoldiersWeapon.MARMOSETS)
	assert_int(recruit.count).is_equal(1)
	assert_int(recruit.marmosets).is_equal(2)
	assert_str(Soldiers.describe(1, Faction.ISLANDER, recruit.weapon)).is_equal(
		"1 dresseur de ouistitis"
	)


func test_a_whole_theft_from_the_enemy_port_to_the_village() -> void:
	assert_str(_steal()).is_empty()
	assert_int(_trainer.marmosets).is_equal(1)
	_simulation.advance(20.0)
	# Ce que le port a en plus grande quantité, et une seule cargaison.
	assert_int(_port.stock_of(Goods.STONE)).is_equal(4)
	assert_int(_port.stock_of(Goods.FOOD)).is_equal(2)
	assert_array(_trainer.loot).contains_exactly([Goods.STONE])
	assert_int(_trainer.marmosets).is_equal(2)
	assert_dict(_state.marmosets).is_empty()
	var player: Player = _state.players[ISLANDER_ID]
	var village: Port = _state.ports_of(ISLANDER_ID)[0]
	var before: int = village.stock_of(Goods.STONE)
	assert_int(player.score).is_equal(0)
	assert_str(_simulation.submit(
		ISLANDER_ID, SoldiersSystem.move_order(_trainer.id, VILLAGE - Vector2(20, 0))
	)).is_empty()
	assert_str(_simulation.submit(
		ISLANDER_ID, SoldiersSystem.run_order(_trainer.id)
	)).is_empty()
	_simulation.advance(20.0)
	assert_array(_trainer.loot).is_empty()
	assert_int(village.stock_of(Goods.STONE)).is_equal(before + 1)
	assert_int(player.score).is_equal(25)
	assert_int(player.happiness.points).is_equal(1)
	assert_array(_types(ISLANDER_ID)).contains([MarmosetSystem.FETCHED, MarmosetSystem.DELIVERED])


func test_a_trainer_neither_digs_nor_fights_hand_to_hand() -> void:
	assert_str(_simulation.submit(ISLANDER_ID, TrenchSystem.dig_order(_trainer.id))).contains("creuse")
	var blades: Soldiers = _state.add_soldiers(PIRATE_ID, HIDEOUT + Vector2(3, 0))
	blades.weapon = SoldiersWeapon.SABRE
	_simulation.advance(0.1)
	assert_bool(_trainer.is_hand_to_hand).is_false()


func test_a_port_loses_one_load_a_minute_at_most() -> void:
	var other: Soldiers = _add_trainer(HIDEOUT + Vector2(0, 6))
	assert_str(_steal()).is_empty()
	assert_str(_steal(other)).contains("déjà")
	_simulation.advance(20.0)
	assert_str(_steal(other)).contains("gardes")
	assert_int(_port.stock_of(Goods.STONE)).is_equal(4)
	# Même deux camps à la fois : le second fouille pour rien.
	_port.theft_wait = 0.0
	assert_str(_steal(other)).is_empty()
	_port.theft_wait = 30.0
	_simulation.advance(20.0)
	assert_int(_port.stock_of(Goods.STONE)).is_equal(4)
	assert_array(_types(ISLANDER_ID)).contains([MarmosetSystem.EMPTY_HANDED])
	_simulation.advance(20.0)
	assert_str(_steal(other)).is_empty()


func test_the_wood_of_the_first_sawmill_is_never_stolen() -> void:
	_balance.sawmill_cost = {Goods.WOOD: 2}
	_port.is_keeping_wood = true
	_port.stockpile = {Goods.WOOD: 2}
	assert_str(_steal()).is_empty()
	_simulation.advance(20.0)
	assert_int(_port.stock_of(Goods.WOOD)).is_equal(2)
	assert_array(_trainer.loot).is_empty()
	_port.stockpile = {Goods.WOOD: 3}
	assert_str(_steal()).is_empty()
	_simulation.advance(20.0)
	assert_int(_port.stock_of(Goods.WOOD)).is_equal(2)


func test_a_trainer_carries_two_loads() -> void:
	_trainer.loot = [Goods.WOOD, Goods.FOOD]
	assert_str(_steal()).contains("place")


func test_a_port_too_far_or_his_own_is_refused() -> void:
	_trainer.position = Vector2(61, 0)
	assert_str(_steal()).contains("60 unités")
	_trainer.position = HIDEOUT
	assert_str(_simulation.submit(
		ISLANDER_ID, MarmosetSystem.steal_order(_trainer.id, VILLAGE)
	)).is_equal("Désignez un port ennemi")


func test_a_port_of_another_island_is_refused_with_the_reason() -> void:
	var map: SeaMap = CaribbeanMap.create()
	var simulation := Simulation.new(MatchConfig.create(
		[Faction.ISLANDER, Faction.FRENCH], [map.start_positions[0], map.start_positions[1]], 1000,
		map, [map.start_ports[0], map.start_ports[1]]
	), _balance)
	var state: Match = simulation._state
	var home: Port = state.ports_of(ISLANDER_ID)[0]
	var trainer: Soldiers = state.add_soldiers(
		ISLANDER_ID, state.land.nearest_walkable(home.position, 40.0), SoldiersWeapon.MARMOSETS
	)
	_balance.theft_range = 100000.0
	assert_str(simulation.submit(
		ISLANDER_ID, MarmosetSystem.steal_order(trainer.id, state.ports_of(FRENCH_ID)[0].position)
	)).contains("autre terre")
	# Un port de la même île se vole, sur le vrai relief et sous les vrais canons.
	_balance.port_cannon_range = 60.0
	var target: Port = state.add_port(FRENCH_ID, home.position)
	home.position = Vector2(-9999, -9999)
	target.stockpile = {Goods.FOOD: 3}
	assert_str(simulation.submit(
		ISLANDER_ID, MarmosetSystem.steal_order(trainer.id, target.position)
	)).is_empty()
	simulation.advance(30.0)
	assert_array(trainer.loot).contains_exactly([Goods.FOOD])


func test_soldiers_in_reach_make_the_theft_fail() -> void:
	_state.add_soldiers(FRENCH_ID, Vector2(14, 6))
	_take_all_events()
	assert_str(_steal()).is_empty()
	_simulation.advance(20.0)
	assert_int(_port.stock_of(Goods.STONE)).is_equal(5)
	assert_array(_trainer.loot).is_empty()
	# Il rentre sain et sauf.
	assert_int(_trainer.marmosets).is_equal(2)
	assert_array(_types(ISLANDER_ID)).contains([LandCombatSystem.ALERT])


func test_a_shot_makes_him_drop_what_he_carries() -> void:
	assert_str(_steal()).is_empty()
	var marmoset: Marmoset = _state.marmosets.values()[0]
	_simulation.advance(10.5)
	assert_bool(marmoset.is_loaded).is_true()
	assert_int(_port.stock_of(Goods.STONE)).is_equal(4)
	_state.add_soldiers(PIRATE_ID, marmoset.position + Vector2(0, 8))
	_simulation.advance(0.2)
	assert_bool(marmoset.is_loaded).is_false()
	assert_int(_port.stock_of(Goods.STONE)).is_equal(5)


func test_a_cannon_in_reach_makes_the_theft_fail() -> void:
	_balance.port_cannon_range = 60.0
	_balance.port_cannon_arc = TAU
	_balance.port_gun_level = 1
	_balance.port_cannon_soldiers_hit = 0.0
	assert_str(_steal()).is_empty()
	_simulation.advance(20.0)
	assert_int(_port.stock_of(Goods.STONE)).is_equal(5)
	assert_array(_trainer.loot).is_empty()
	assert_int(_trainer.marmosets).is_equal(2)


func test_nothing_tells_where_a_hidden_trainer_is() -> void:
	assert_str(_steal()).is_empty()
	var has_seen: bool = false
	var alerts: Array[MatchEvent] = []
	for _step: int in 200:
		_simulation.advance(0.1)
		var data: Dictionary = _simulation.view_for(FRENCH_ID).to_dict()
		assert_array(data["soldiers"] as Array).is_empty()
		for seen: Dictionary in data["marmosets"]:
			has_seen = true
			assert_bool(seen.has("trainer_id") or seen.has("goods")).is_false()
			assert_float((seen["position"] as Vector2).length()).is_less(_balance.port_vision + 0.1)
		for event: MatchEvent in _simulation.take_events(FRENCH_ID):
			alerts.append(event)
			assert_str(str(event.data)).not_contains(str(_trainer.position))
			assert_str(str(event.data)).not_contains(str(_trainer.id) + ",")
		assert_array(_simulation.take_events(PIRATE_ID)).is_empty()
		assert_dict(_simulation.view_for(PIRATE_ID).marmosets).is_empty()
	assert_bool(has_seen).is_true()
	assert_int(alerts.size()).is_equal(1)
	assert_int(alerts[0].data["kind"]).is_equal(LandCombatSystem.Kind.THEFT)
	assert_vector(alerts[0].data["position"]).is_equal(FRENCH_PORT)
	assert_int(alerts[0].data["goods"]).is_equal(Goods.STONE)


func test_a_marmoset_left_behind_is_lost_then_replaced_at_the_village() -> void:
	assert_str(_steal()).is_empty()
	var ship: Ship = _state.add_ship(ISLANDER_ID, Vector2(50, 30), 0.0)
	_trainer.ship_id = ship.id
	_simulation.advance(0.1)
	assert_dict(_state.marmosets).is_empty()
	assert_array(_types(ISLANDER_ID)).contains([MarmosetSystem.LOST])
	_trainer.ship_id = 0
	_trainer.position = HIDEOUT
	var order: Order = MarmosetSystem.replace_order(_trainer.id)
	assert_str(_simulation.submit(ISLANDER_ID, order)).contains("villages")
	_trainer.position = VILLAGE - Vector2(20, 0)
	var troop: Troop = _state.players[ISLANDER_ID].troop
	troop.count = 0
	assert_str(_simulation.submit(ISLANDER_ID, order)).is_equal(Troop.NO_FREE)
	troop.count = 3
	assert_str(_simulation.submit(ISLANDER_ID, order)).is_empty()
	assert_int(_trainer.marmosets).is_equal(2)
	assert_int(troop.count).is_equal(2)
	assert_str(_simulation.submit(ISLANDER_ID, order)).contains("tous")


func test_loot_crosses_the_sea_with_its_trainer() -> void:
	var ship: Ship = _state.add_ship(ISLANDER_ID, VILLAGE + Vector2(0, -20), 0.0, ShipClass.SMALL)
	_trainer.loot = [Goods.STONE]
	_trainer.ship_id = ship.id
	_simulation.advance(1.0)
	assert_array(_trainer.loot).contains_exactly([Goods.STONE])
	assert_str(_simulation.submit(
		ISLANDER_ID, SoldiersSystem.land_order([ship.id], VILLAGE + Vector2(0, -15))
	)).is_empty()
	_simulation.advance(20.0)
	assert_array(_trainer.loot).is_empty()
	assert_int(_state.players[ISLANDER_ID].score).is_equal(25)


func test_he_neither_fights_nor_takes_nor_guards_a_port() -> void:
	var foe: Soldiers = _state.add_soldiers(PIRATE_ID, HIDEOUT + Vector2(3, 0))
	assert_str(_simulation.submit(
		ISLANDER_ID, LandCombatSystem.attack_order(_trainer.id, foe.position)
	)).contains("ne se bat pas")
	_simulation.advance(10.0)
	assert_int(foe.count).is_equal(6)
	assert_bool(_state.soldiers.has(_trainer.id)).is_false()
	_state.soldiers.clear()
	_add_trainer(FRENCH_PORT + Vector2(18, 0))
	_simulation.advance(_balance.port_capture_time + 2.0)
	assert_int(_port.owner_id).is_equal(FRENCH_ID)


func _add_trainer(place: Vector2) -> Soldiers:
	return _state.add_soldiers(ISLANDER_ID, place, SoldiersWeapon.MARMOSETS)


func _steal(trainer: Soldiers = _trainer) -> String:
	return _simulation.submit(ISLANDER_ID, MarmosetSystem.steal_order(trainer.id, FRENCH_PORT))


func _take_all_events() -> void:
	for player_id: int in _state.players:
		_simulation.take_events(player_id)


func _types(player_id: int) -> Array:
	return _simulation.take_events(player_id).map(
		func(event: MatchEvent) -> StringName: return event.type
	)
