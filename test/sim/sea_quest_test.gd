extends GdUnitTestSuite
## Quêtes maritimes. Le joueur 1 est français, le 2 pirate, le 3 espagnol. Les navires des
## quêtes n'ont pas de joueur.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const SPANISH_ID: int = 3
const WAIT: float = 5.0

var _balance: Balance
var _simulation: Simulation
var _state: Match


func before_test() -> void:
	_start(_small_sea(), [Vector2(-300, -300), Vector2(-300, 0), Vector2(-300, 300)])


func test_each_faction_gets_its_sea_quest_beside_the_colony_one() -> void:
	_state.players[PIRATE_ID].quest_times[QuestKind.Origin.COLONY] = WAIT
	_simulation.advance(WAIT + 0.5)
	assert_str(_quest(FRENCH_ID).kind_id).is_equal(&"furs")
	assert_str(_quest(SPANISH_ID).kind_id).is_equal(&"galleon")
	assert_array(_quests(PIRATE_ID).map(func(quest: Quest) -> StringName: return quest.kind_id)) \
		.contains_exactly_in_any_order([&"tavern_feast", &"convoy"])
	# Personne ne prend la mer avant la réponse.
	assert_int(_neutral_ships().size()).is_equal(0)
	assert_int(_quest(SPANISH_ID).route.size()).is_equal(0)


func test_the_convoy_sails_the_route_only_its_hunter_knows() -> void:
	_accept(PIRATE_ID)
	assert_int(_neutral_ships(Neutral.CONVOY).size()).is_equal(3)
	var route: PackedVector2Array = _view(PIRATE_ID).players[PIRATE_ID].quests[0].route
	assert_int(route.size()).is_greater(1)
	assert_array(_view(FRENCH_ID).players[PIRATE_ID].quests).is_empty()
	for _step: int in 40:
		_simulation.advance(1.0)
		for ship: Ship in _merchants():
			assert_float(_distance_to(route, ship.position)).is_less(60.0)


func test_sinking_one_ship_of_the_convoy_wins_the_quest() -> void:
	_accept(PIRATE_ID)
	var points: int = _state.players[PIRATE_ID].skill_points
	var score: int = _state.players[PIRATE_ID].score
	var target: Ship = _merchants()[0]
	target.hull = 1.0
	var hunter: Ship = _state.add_ship(PIRATE_ID, target.position + target.larboard() * 20.0, target.heading)
	TestBalance.sure_shots(_balance)
	_submit(PIRATE_ID, AttackSystem.attack_order([hunter.id], target.id))
	_simulation.advance(0.2)
	assert_dict(_state.ships).not_contains_keys([target.id])
	assert_array(_done(PIRATE_ID)).contains_exactly([&"convoy"])
	assert_int(_state.players[PIRATE_ID].skill_points).is_equal(points + 1)
	assert_int(_state.players[PIRATE_ID].score).is_equal(score + _balance.quest_points)


func test_boarding_a_convoy_ship_pays_like_a_merchant_ship() -> void:
	_accept(PIRATE_ID)
	var target: Ship = _merchants()[0]
	target.hull = 40.0
	# Le convoi part d'un bord au hasard : le reste passe au bord opposé, sinon il peut couler
	# la prise.
	for other: Ship in _neutral_ships(Neutral.CONVOY):
		if other != target:
			other.position = -other.position
	var hunter: Ship = _state.add_ship(PIRATE_ID, target.position + target.larboard() * 6.0, target.heading)
	assert_str(_submit(PIRATE_ID, BoardingSystem.board_order([hunter.id], target.id))).is_empty()
	_simulation.advance(_balance.boarding_time + 6.0)
	assert_int(target.owner_id).is_equal(PIRATE_ID)
	assert_int(target.convoy_id).is_equal(0)
	assert_array(_done(PIRATE_ID)).contains_exactly([&"convoy"])
	# Comme un navire marchand qui porte la plus petite commande, et la quête en plus.
	assert_int(_state.players[PIRATE_ID].score).is_equal(
		_balance.boarding_points + _balance.stolen_cargo_points * _balance.commission_smallest
		+ _balance.quest_points
	)
	assert_str(_submit(
		PIRATE_ID, MovementSystem.move_order([target.id], Vector2.ZERO)
	)).is_empty()


func test_another_player_may_loot_the_convoy_without_winning() -> void:
	_accept(PIRATE_ID)
	var target: Ship = _merchants()[0]
	target.hull = 1.0
	var thief: Ship = _state.add_ship(FRENCH_ID, target.position + target.larboard() * 20.0, target.heading)
	TestBalance.sure_shots(_balance)
	_submit(FRENCH_ID, AttackSystem.attack_order([thief.id], target.id))
	_simulation.advance(0.2)
	assert_dict(_state.ships).not_contains_keys([target.id])
	assert_array(_done(PIRATE_ID)).is_empty()
	assert_int(_quest(PIRATE_ID).progress).is_equal(0)


func test_a_convoy_that_leaves_loses_the_quest_and_another_comes() -> void:
	_accept(PIRATE_ID)
	_simulation.take_events(PIRATE_ID)
	_wait_until_gone(300.0)
	assert_int(_neutral_ships().size()).is_equal(0)
	assert_dict(_state.convoys).is_empty()
	assert_array(_events(PIRATE_ID)).contains([QuestSystem.FAILED])
	assert_array(_done(PIRATE_ID)).is_empty()
	_state.players[PIRATE_ID].quest_times[QuestKind.Origin.SEA] = _state.time
	_simulation.advance(1.0)
	assert_str(_quest(PIRATE_ID).kind_id).is_equal(&"convoy")


func test_an_abandoned_convoy_still_leaves_the_map() -> void:
	_accept(PIRATE_ID)
	_submit(PIRATE_ID, QuestSystem.decline_order(_quest(PIRATE_ID).id))
	_wait_until_gone(300.0)
	assert_dict(_state.convoys).is_empty()
	assert_array(_done(PIRATE_ID)).is_empty()


## Ni un port, ni un navire marchand que personne ne commande n'ouvrent le feu les premiers.
## Le convoi non plus.
func test_nobody_fires_without_being_attacked() -> void:
	_accept(PIRATE_ID)
	var target: Ship = _merchants()[0]
	var idle: Ship = _state.add_ship(FRENCH_ID, target.position + target.larboard() * 20.0, target.heading)
	idle.is_trader = true
	_state.add_port(FRENCH_ID, target.position + Vector2(20, 0))
	var before: Dictionary[int, float] = {}
	for ship: Ship in _neutral_ships():
		before[ship.id] = ship.hull
	_simulation.advance(8.0)
	assert_float(idle.hull).is_equal(_balance.max_hull_of(idle))
	for ship: Ship in _neutral_ships():
		assert_float(ship.hull).is_equal(before[ship.id])


## « Feu à volonté » vise aussi les navires sans joueur ; une autre attitude les laisse passer.
func test_a_ship_firing_at_will_attacks_a_convoy() -> void:
	_accept(PIRATE_ID)
	var target: Ship = _merchants()[0]
	var side: Vector2 = target.position + target.larboard() * 20.0
	var idle: Ship = _state.add_ship(FRENCH_ID, side, target.heading)
	idle.fire_stance = FireStance.HOLD
	_simulation.advance(1.0)
	assert_bool(_state.convoys.values()[0].is_foe(Neutral.CONVOY, FRENCH_ID)).is_false()
	idle.fire_stance = FireStance.FREE
	_simulation.advance(1.0)
	assert_bool(_state.convoys.values()[0].is_foe(Neutral.CONVOY, FRENCH_ID)).is_true()


func test_the_escort_answers_only_its_attacker() -> void:
	_accept(PIRATE_ID)
	var target: Ship = _merchants()[0]
	var hunter: Ship = _state.add_ship(PIRATE_ID, target.position + target.larboard() * 25.0, target.heading)
	hunter.hull = 100000.0
	var witness: Ship = _state.add_ship(FRENCH_ID, target.position - target.larboard() * 60.0)
	# À volonté, il attaquerait le convoi quand sa route le rapproche, et l'escorte riposterait.
	witness.fire_stance = FireStance.HOLD
	_submit(PIRATE_ID, AttackSystem.attack_order([hunter.id], target.id))
	_simulation.advance(10.0)
	assert_float(hunter.hull).is_less(100000.0)
	assert_float(witness.hull).is_equal(_balance.max_hull_of(witness))
	assert_bool(_neutral_ships(Neutral.CONVOY).any(
		func(ship: Ship) -> bool: return ship.attack_target_id == hunter.id
	)).is_true()


## Une bordée ou un naufrage que personne ne voit n'est annoncé à personne.
func test_ships_without_a_player_are_seen_only_in_sight() -> void:
	_accept(PIRATE_ID)
	for ship: Ship in _neutral_ships():
		ship.position = Vector2(400, 400) + Vector2(30.0 * (ship.id % 3), 0)
	for player_id: int in _state.players:
		assert_array(_view(player_id).ships.values().filter(
			func(ship: Ship) -> bool: return Neutral.is_neutral(ship.owner_id)
		)).is_empty()
		_simulation.take_events(player_id)
	var sunk: Ship = _merchants()[1]
	sunk.hull = 0.0
	_simulation.advance(0.1)
	for player_id: int in _state.players:
		assert_array(_events(player_id)).not_contains([SinkingSystem.SUNK])
	_state.add_ship(FRENCH_ID, Vector2(400, 340))
	assert_array(_view(FRENCH_ID).ships.values().filter(
		func(ship: Ship) -> bool: return ship.owner_id == Neutral.CONVOY
	)).is_not_empty()


func test_the_galleon_reaches_the_port_and_leaves() -> void:
	_balance.corsairs = 0
	_accept(SPANISH_ID)
	var galleon: Ship = _neutral_ships(Neutral.GALLEON)[0]
	assert_float(galleon.position.x).is_greater(400.0)
	_wait_until_gone(300.0)
	assert_array(_done(SPANISH_ID)).contains_exactly([&"galleon"])
	assert_int(_neutral_ships().size()).is_equal(0)


func test_corsairs_sink_a_galleon_left_alone() -> void:
	seed(1)
	_state.dice.seed = 1
	_accept(SPANISH_ID)
	assert_int(_neutral_ships(Neutral.CORSAIRS).size()).is_equal(2)
	_wait_until_gone(400.0)
	assert_array(_done(SPANISH_ID)).is_empty()
	assert_array(_events(SPANISH_ID)).contains([QuestSystem.FAILED])
	assert_dict(_state.convoys).is_empty()


func test_a_galleon_with_two_defenders_gets_through() -> void:
	_accept(SPANISH_ID)
	var galleon: Ship = _neutral_ships(Neutral.GALLEON)[0]
	var defenders: Array[int] = []
	for side: float in [-1.0, 1.0]:
		defenders.append(_state.add_ship(
			SPANISH_ID, galleon.position + Vector2(-30, 25.0 * side), PI, ShipClass.FRIGATE
		).id)
	for _second: int in 400:
		if _quests(SPANISH_ID).is_empty():
			break
		var seen: Array = _view(SPANISH_ID).ships.values().filter(
			func(ship: Ship) -> bool: return ship.owner_id == Neutral.CORSAIRS
		)
		var alive: Array[int] = defenders.filter(
			func(id: int) -> bool: return _state.ships.has(id)
		)
		if not alive.is_empty() and not seen.is_empty():
			if _state.ships[alive[0]].attack_target_id == 0:
				_submit(SPANISH_ID, AttackSystem.attack_order(alive, (seen[0] as Ship).id))
		elif not alive.is_empty() and _state.ships.has(galleon.id):
			_submit(SPANISH_ID, MovementSystem.move_order(alive, galleon.position))
		_simulation.advance(1.0)
	assert_array(_done(SPANISH_ID)).contains_exactly([&"galleon"])


## Même à volonté, un navire épargne le galion que son joueur protège ; pas celui d'un autre.
func test_only_the_protector_spares_the_galleon() -> void:
	_balance.corsairs = 0
	_accept(SPANISH_ID)
	var galleon: Ship = _neutral_ships(Neutral.GALLEON)[0]
	var convoy: Convoy = _state.convoys[galleon.convoy_id]
	_state.add_ship(SPANISH_ID, galleon.position + galleon.larboard() * 20.0, galleon.heading)
	_simulation.advance(1.0)
	assert_bool(convoy.is_foe(Neutral.GALLEON, SPANISH_ID)).is_false()
	_state.add_ship(PIRATE_ID, galleon.position - galleon.larboard() * 20.0, galleon.heading)
	_simulation.advance(1.0)
	assert_bool(convoy.is_foe(Neutral.GALLEON, PIRATE_ID)).is_true()


func test_the_galleon_changes_port_with_its_quest() -> void:
	_balance.corsairs = 0
	_accept(SPANISH_ID)
	var lost: Port = _state.ports_of(SPANISH_ID)[0]
	_state.add_port(SPANISH_ID, Vector2(-100, -100))
	lost.owner_id = FRENCH_ID
	_wait_until_gone(300.0)
	assert_array(_done(SPANISH_ID)).contains_exactly([&"galleon"])


func test_a_galleon_without_any_port_sails_home() -> void:
	_balance.corsairs = 0
	_accept(SPANISH_ID)
	_simulation.advance(5.0)
	_state.ports_of(SPANISH_ID)[0].owner_id = FRENCH_ID
	_wait_until_gone(300.0)
	assert_int(_neutral_ships().size()).is_equal(0)
	assert_array(_done(SPANISH_ID)).is_empty()


func test_furs_count_when_exported_after_the_answer() -> void:
	_simulation.advance(WAIT + 0.5)
	_export(Goods.FURS)
	assert_int(_quest(FRENCH_ID).progress).is_equal(0)
	_accept(FRENCH_ID)
	_export(Goods.GOLD)
	assert_int(_quest(FRENCH_ID).progress).is_equal(0)
	for sold: int in 4:
		_export(Goods.FURS)
		assert_int(_quest(FRENCH_ID).progress).is_equal(sold + 1)
	_export(Goods.FURS)
	assert_array(_done(FRENCH_ID)).contains_exactly([&"furs"])
	assert_int(_state.ports_of(FRENCH_ID)[0].stock_of(Goods.GOLD)).is_greater_equal(10)


func test_furs_ordered_by_the_metropole_count_too() -> void:
	_accept(FRENCH_ID)
	var trader: Ship = _state.add_ship(FRENCH_ID, Vector2(-250, -300))
	trader.is_trader = true
	trader.hold.assign([Goods.FURS, Goods.FURS])
	trader.quay_time_left = 0.1
	_simulation.advance(0.5)
	assert_int(_quest(FRENCH_ID).progress).is_equal(2)


## Sur la vraie carte, d'un bord à l'autre et jusqu'à chaque port : rien ne se bloque.
func test_convoys_and_galleons_never_get_stuck_on_the_real_map(
	run: int, test_parameters := [[0], [1], [2]]
) -> void:
	seed(run + 1)
	var map: SeaMap = CaribbeanMap.create()
	_start(map, _spread(map.all_ports()))
	_balance.corsairs = 0
	_accept(PIRATE_ID)
	_accept(SPANISH_ID)
	_wait_until_gone(900.0)
	assert_int(_neutral_ships().size()).is_equal(0)
	assert_array(_done(SPANISH_ID)).contains_exactly([&"galleon"])


func _start(map: SeaMap, homes: Array[Vector2]) -> void:
	_balance = TestBalance.sure_boarding(Balance.new())
	_balance.storm_count = 0
	# Une seule tranche, sans fin : chaque test choisit ses heures.
	_balance.quest_slice = 1.0e9
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE, Faction.SPANISH],
		[homes[0] + Vector2(25, 0), homes[1] + Vector2(25, 0), homes[2] + Vector2(25, 0)],
		100000, map, homes
	), _balance)
	_state = _simulation._state
	for player: Player in _state.players.values():
		player.quest_times[QuestKind.Origin.COLONY] = INF
		player.quest_times[QuestKind.Origin.SEA] = WAIT


func _small_sea() -> SeaMap:
	var map: SeaMap = SeaMap.open_sea()
	map.bounds = Rect2(-500, -500, 1000, 1000)
	return map


func _spread(places: PackedVector2Array) -> Array[Vector2]:
	var homes: Array[Vector2] = []
	for index: int in 3:
		homes.append(places[(index * places.size()) / 3])
	return homes


func _export(goods: int) -> void:
	var ship: Ship = _state.add_ship(
		FRENCH_ID, Vector2(_state.map.europe_edge_x() - 5.0, -300)
	)
	ship.cargo = goods
	_simulation.advance(0.2)
	_state.voyages.erase(ship.id)


func _wait_until_gone(limit: float) -> void:
	var waited: float = 0.0
	while not _state.convoys.is_empty() and waited < limit:
		_simulation.advance(1.0)
		waited += 1.0


func _accept(player_id: int) -> void:
	while _quests(player_id).is_empty():
		_simulation.advance(0.5)
	assert_str(_submit(player_id, QuestSystem.accept_order(_quest(player_id).id))).is_empty()


func _submit(player_id: int, order: Order) -> String:
	return _simulation.submit(player_id, order)


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())


func _quests(player_id: int) -> Array[Quest]:
	return _state.players[player_id].quests


func _quest(player_id: int) -> Quest:
	return _quests(player_id)[0]


func _done(player_id: int) -> Array[StringName]:
	return _state.players[player_id].quests_done.keys()


func _neutral_ships(side: int = 0) -> Array[Ship]:
	return _state.ships.values().filter(func(ship: Ship) -> bool:
		return Neutral.is_neutral(ship.owner_id) and side in [0, ship.owner_id]
	)


func _merchants() -> Array[Ship]:
	return _neutral_ships(Neutral.CONVOY).filter(
		func(ship: Ship) -> bool: return ship.ship_class == ShipClass.GALLEON
	)


func _distance_to(route: PackedVector2Array, place: Vector2) -> float:
	var nearest: float = INF
	for index: int in route.size() - 1:
		nearest = minf(nearest, place.distance_to(
			Geometry2D.get_closest_point_to_segment(place, route[index], route[index + 1])
		))
	return nearest


func _events(player_id: int) -> Array[StringName]:
	var types: Array[StringName] = []
	for event: MatchEvent in _simulation.take_events(player_id):
		types.append(event.type)
	return types
