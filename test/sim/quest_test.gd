extends GdUnitTestSuite
## Quêtes de la colonie. Le joueur 1 est français, le 2 pirate, le 3 espagnol ; chacun a un
## port et un navire à côté.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const SPANISH_ID: int = 3
const PLAYERS: Array[int] = [FRENCH_ID, PIRATE_ID, SPANISH_ID]
const PLACE: Vector2 = Vector2(0, 20)
const WAIT: float = 10.0

var _balance: Balance
var _simulation: Simulation
var _state: Match


func before_test() -> void:
	_balance = TestBalance.free_wood()
	_balance.storm_count = 0
	_balance.quest_first_wait = WAIT
	# Les quêtes maritimes ont leur propre test.
	_balance.sea_quest_first_wait = INF
	_balance.quest_wait = WAIT * 2.0
	_balance.quest_wait_spread = 0.0
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE, Faction.SPANISH],
		[Vector2(40, 0), Vector2(40, 1000), Vector2(40, 2000)], 1000, SeaMap.open_sea(),
		[Vector2.ZERO, Vector2(0, 1000), Vector2(0, 2000)]
	), _balance)
	_state = _simulation._state


func test_the_first_quest_comes_after_two_minutes_then_every_four() -> void:
	var balance := Balance.new()
	assert_float(balance.quest_first_wait).is_equal(120.0)
	assert_float(balance.quest_wait).is_equal(240.0)


func test_a_traveller_offers_each_faction_its_quest() -> void:
	_simulation.advance(WAIT - 1.0)
	for player_id: int in PLAYERS:
		assert_array(_quests(player_id)).is_empty()
	_simulation.advance(1.5)
	for player_id: int in PLAYERS:
		var quest: Quest = _quest(player_id)
		assert_bool(quest.is_accepted).is_false()
		assert_int(quest.progress).is_equal(0)
		assert_int(quest.port_id).is_equal(_port(player_id).id)
		assert_array(_events(player_id)).contains([QuestSystem.OFFERED])
	assert_str(_quest(FRENCH_ID).kind_id).is_equal(&"governor_feast")
	assert_str(_quest(PIRATE_ID).kind_id).is_equal(&"tavern_feast")
	assert_str(_quest(SPANISH_ID).kind_id).is_equal(&"sardine_feast")


func test_the_traveller_prefers_the_trading_post() -> void:
	var second: Port = _state.add_port(FRENCH_ID, Vector2(500, 0))
	second.add_building(Building.TRADING_POST, second.position + PLACE)
	_simulation.advance(WAIT + 0.5)
	assert_int(_quest(FRENCH_ID).port_id).is_equal(second.id)


func test_pirates_make_rum_for_the_tavern_feast() -> void:
	_accept(PIRATE_ID)
	_balance.max_stockpile = 10
	var port: Port = _port(PIRATE_ID)
	port.add_building(Building.DISTILLERY, port.position + PLACE)
	port.stockpile = {Goods.FOOD: 8, Goods.RUM: 3}
	var points: int = _points(PIRATE_ID)
	for made: int in [1, 2, 3]:
		while port.stock_of(Goods.RUM) < 3 + made:
			_simulation.advance(Simulation.STEP)
		# Le rhum déjà en stock ne compte pas.
		assert_int(_quest(PIRATE_ID).progress).is_equal(made)
	assert_int(port.stock_of(Goods.GOLD)).is_equal(0)
	_simulation.advance(_balance.refining_time[0] * 1.5)
	assert_array(_done(PIRATE_ID)).contains_exactly([&"tavern_feast"])
	assert_int(_points(PIRATE_ID)).is_equal(points + 1)
	assert_int(port.stock_of(Goods.GOLD)).is_equal(10)


func test_the_french_muster_three_units_already_trained_or_not() -> void:
	for index: int in 2:
		_muster(FRENCH_ID)
	# Un canonnier n'est pas un mousquetaire.
	_state.add_soldiers(FRENCH_ID, PLACE, SoldiersWeapon.CANNON)
	_simulation.advance(WAIT + 0.5)
	assert_int(_quest(FRENCH_ID).progress).is_equal(0)
	_accept(FRENCH_ID)
	_simulation.advance(0.5)
	assert_int(_quest(FRENCH_ID).progress).is_equal(2)
	_muster(FRENCH_ID)
	_simulation.advance(0.5)
	assert_array(_done(FRENCH_ID)).contains_exactly([&"governor_feast"])
	assert_int(_port(FRENCH_ID).stock_of(Goods.GOLD)).is_equal(10)


func test_the_spanish_hunt_a_whale() -> void:
	_accept(SPANISH_ID)
	var food: int = _port(SPANISH_ID).stock_of(Goods.FOOD)
	_catch_a_whale(SPANISH_ID)
	assert_array(_done(SPANISH_ID)).contains_exactly([&"sardine_feast"])
	assert_int(_port(SPANISH_ID).stock_of(Goods.FOOD)).is_greater_equal(food + 10)


func test_nothing_counts_before_the_quest_is_accepted() -> void:
	_simulation.advance(WAIT + 0.5)
	_catch_a_whale(SPANISH_ID)
	assert_int(_quest(SPANISH_ID).progress).is_equal(0)
	assert_array(_done(SPANISH_ID)).is_empty()


func test_the_reward_goes_over_the_stock_limit_and_is_paid_once() -> void:
	_accept(FRENCH_ID)
	var port: Port = _port(FRENCH_ID)
	var limit: int = port.stockpile_limit(_balance)
	port.stockpile = {Goods.GOLD: limit}
	var points: int = _points(FRENCH_ID)
	for index: int in 5:
		_muster(FRENCH_ID)
	_simulation.advance(WAIT)
	assert_int(port.stock_of(Goods.GOLD)).is_equal(limit + 10)
	assert_int(_points(FRENCH_ID)).is_equal(points + 1)
	assert_array(_quests(FRENCH_ID)).is_empty()


func test_an_ignored_quest_waits_alone_and_blocks_nothing() -> void:
	_simulation.advance(WAIT + 0.5)
	var quest_id: int = _quest(FRENCH_ID).id
	_simulation.advance(WAIT * 6.0)
	assert_int(_quests(FRENCH_ID).size()).is_equal(1)
	assert_int(_quest(FRENCH_ID).id).is_equal(quest_id)
	assert_str(_submit(
		FRENCH_ID, MovementSystem.move_order([_ship(FRENCH_ID).id], Vector2(200, 0))
	)).is_empty()


func test_a_refused_quest_leaves_and_another_comes_later() -> void:
	_simulation.advance(WAIT + 0.5)
	var quest_id: int = _quest(FRENCH_ID).id
	assert_str(_submit(FRENCH_ID, QuestSystem.decline_order(quest_id))).is_empty()
	assert_array(_quests(FRENCH_ID)).is_empty()
	_simulation.advance(WAIT * 2.0 - 1.0)
	assert_array(_quests(FRENCH_ID)).is_empty()
	_simulation.advance(1.5)
	# Refusée, elle revient telle quelle.
	assert_int(_quest(FRENCH_ID).level).is_equal(1)
	assert_int(_quest(FRENCH_ID).id).is_not_equal(quest_id)
	assert_array(_done(FRENCH_ID)).is_empty()


func test_an_accepted_quest_can_be_given_up() -> void:
	_accept(SPANISH_ID)
	assert_str(_submit(
		SPANISH_ID, QuestSystem.accept_order(_quest(SPANISH_ID).id)
	)).contains("déjà accepté")
	assert_str(_submit(
		SPANISH_ID, QuestSystem.decline_order(_quest(SPANISH_ID).id)
	)).is_empty()
	_catch_a_whale(SPANISH_ID)
	assert_array(_done(SPANISH_ID)).is_empty()


func test_only_its_player_can_answer_and_knows_of_it() -> void:
	_simulation.advance(WAIT + 0.5)
	var quest_id: int = _quest(FRENCH_ID).id
	assert_str(_submit(PIRATE_ID, QuestSystem.accept_order(quest_id))).contains("plus proposée")
	assert_bool(_quest(FRENCH_ID).is_accepted).is_false()
	assert_array(_view(PIRATE_ID).players[FRENCH_ID].quests).is_empty()
	_submit(FRENCH_ID, QuestSystem.accept_order(quest_id))
	for index: int in 3:
		_muster(FRENCH_ID)
	_simulation.advance(0.5)
	assert_array(_events(FRENCH_ID)).contains([QuestSystem.COMPLETED])
	assert_array(_events(PIRATE_ID)).not_contains([QuestSystem.COMPLETED])


func test_a_finished_quest_returns_with_a_bigger_goal() -> void:
	_accept(SPANISH_ID)
	_catch_a_whale(SPANISH_ID)
	_simulation.advance(WAIT * 2.0 + 0.5)
	assert_int(_quest(SPANISH_ID).count).is_equal(2)
	_player(PIRATE_ID).quests_done[&"tavern_feast"] = 1
	_player(PIRATE_ID).quests.clear()
	_simulation.advance(WAIT)
	assert_int(_quest(PIRATE_ID).count).is_equal(6)


## Trois unités est déjà beaucoup : le gouverneur les veut ensuite plus aguerries, jusqu'au
## dernier niveau.
func test_the_governor_then_wants_seasoned_units() -> void:
	var units: Array[Soldiers] = []
	for index: int in 3:
		units.append(_muster(FRENCH_ID))
	_accept(FRENCH_ID)
	_simulation.advance(WAIT * 2.0 + 1.0)
	_accept(FRENCH_ID)
	assert_int(_quest(FRENCH_ID).level).is_equal(2)
	_simulation.advance(0.5)
	assert_int(_quest(FRENCH_ID).progress).is_equal(0)
	for unit: Soldiers in units:
		unit.level = 2
	_simulation.advance(0.5)
	assert_array(_quests(FRENCH_ID)).is_empty()
	_player(FRENCH_ID).quests_done[&"governor_feast"] = _balance.soldiers_highest_level()
	_simulation.advance(WAIT * 3.0)
	assert_array(_quests(FRENCH_ID)).is_empty()


func test_the_quest_follows_when_its_port_is_lost() -> void:
	_accept(SPANISH_ID)
	var lost: Port = _port(SPANISH_ID)
	lost.owner_id = FRENCH_ID
	_simulation.advance(WAIT)
	# Sans port, elle attend.
	assert_int(_quests(SPANISH_ID).size()).is_equal(1)
	var home: Port = _state.add_port(SPANISH_ID, Vector2(0, 2600))
	_catch_a_whale(SPANISH_ID)
	assert_int(home.stock_of(Goods.FOOD)).is_equal(10)


func test_the_view_keeps_quests_after_a_reconnection() -> void:
	_accept(SPANISH_ID)
	var quest: Quest = _view(SPANISH_ID).players[SPANISH_ID].quests[0]
	assert_dict(quest.to_dict()).is_equal(_quest(SPANISH_ID).to_dict())


## La récompense sert : sans hôtel des monnaies, 1 or des pirates remplace 1 ressource.
func test_pirate_gold_replaces_one_missing_resource() -> void:
	_balance.shipyard_cost = {Goods.WOOD: 3}
	for player_id: int in [PIRATE_ID, FRENCH_ID]:
		var port: Port = _port(player_id)
		port.stockpile = {Goods.WOOD: 1, Goods.GOLD: 5}
		var refusal: String = _submit(player_id, BuildingSystem.build_order(
			_state.settlers_of(port)[0].id, Building.SHIPYARD, port.position + PLACE
		))
		if player_id == PIRATE_ID:
			assert_str(refusal).is_empty()
			assert_int(port.stock_of(Goods.GOLD)).is_equal(3)
			assert_int(port.stock_of(Goods.WOOD)).is_equal(0)
			assert_int(_worth_seen_by(PIRATE_ID)).is_equal(1)
		else:
			assert_str(refusal).contains("2 bois")
			assert_int(_worth_seen_by(FRENCH_ID)).is_equal(0)


## Chaque entrée de la liste est complète et possible à finir par ses camps.
func test_every_quest_of_the_list_can_be_finished() -> void:
	var ids: Array[StringName] = []
	for kind: QuestKind in _balance.quests:
		assert_array(ids).not_contains([kind.id])
		ids.append(kind.id)
		assert_str(kind.title).is_not_empty()
		assert_str(kind.story).is_not_empty()
		assert_array(kind.factions).is_not_empty()
		assert_int(kind.count).is_greater(0)
		assert_int(kind.skill_points + kind.reward.size()).is_greater(0)
		for faction: int in kind.factions:
			if kind.goal == QuestKind.Goal.PRODUCE:
				assert_bool(Goods.can_obtain(faction, kind.goods)).is_true()
				assert_bool(Goods.is_natural(kind.goods)).is_false()
			if kind.goal == QuestKind.Goal.MUSTER:
				assert_int(kind.count).is_less_equal(_balance.max_soldiers)


func _worth_seen_by(player_id: int) -> int:
	var view: PlayerView = _view(player_id)
	return UniqueBuilding.gold_worth(view.balance(), [view.ports[_port(player_id).id]])


func _accept(player_id: int) -> void:
	while _state.players[player_id].quests.is_empty():
		_simulation.advance(0.5)
	assert_str(_submit(player_id, QuestSystem.accept_order(_quest(player_id).id))).is_empty()


func _muster(player_id: int) -> Soldiers:
	return _state.add_soldiers(player_id, _port(player_id).position + PLACE)


func _catch_a_whale(player_id: int) -> void:
	var place := Vector2(900, 1500)
	var whale := Whale.new()
	whale.id = -1
	whale.position = place
	whale.home = place
	whale.phase_left = 1000.0
	_state.whales[whale.id] = whale
	var whaler: Ship = _state.add_ship(
		player_id, place - Vector2(20, 0), 0.0, ShipClass.WHALER
	)
	assert_str(_submit(player_id, WhalingSystem.hunt_order([whaler.id], whale.id))).is_empty()
	_balance.harpoon_chance_base = 5.0
	assert_str(_submit(player_id, WhalingSystem.launch_order([whaler.id]))).is_empty()
	_simulation.advance(_balance.whaleboat_time + 0.1)
	assert_dict(_state.whales).not_contains_keys([whale.id])
	_state.ships.erase(whaler.id)


func _submit(player_id: int, order: Order) -> String:
	return _simulation.submit(player_id, order)


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())


func _player(player_id: int) -> Player:
	return _state.players[player_id]


func _quests(player_id: int) -> Array[Quest]:
	return _player(player_id).quests


func _quest(player_id: int) -> Quest:
	return _quests(player_id)[0]


func _done(player_id: int) -> Array[StringName]:
	return _player(player_id).quests_done.keys()


func _points(player_id: int) -> int:
	return _player(player_id).skill_points


func _port(player_id: int) -> Port:
	return _state.ports_of(player_id)[0]


func _ship(player_id: int) -> Ship:
	for ship: Ship in _state.ships.values():
		if ship.owner_id == player_id:
			return ship
	return null


func _events(player_id: int) -> Array[StringName]:
	var types: Array[StringName] = []
	for event: MatchEvent in _simulation.take_events(player_id):
		types.append(event.type)
	return types
