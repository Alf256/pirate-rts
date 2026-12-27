extends GdUnitTestSuite
## Tirer sur une baleine au canon. Le joueur 1 est français, le 2 pirate, loin l'un de l'autre.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const PLACE := Vector2(600, 0)
## Hors de vue de la baleine, et la baleine hors de vue de lui.
const FAR := Vector2(600, 1200)

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _whale: Whale
var _ship: Ship


func before_test() -> void:
	_balance = Balance.new()
	_balance.shots_per_gun = 1000000  # Les munitions sont testées dans magazine_test.
	_balance.port_cannon_damage = 0.0
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(40, 0), Vector2(0, 1960)], 1000,
		SeaMap.open_sea(), [Vector2.ZERO, Vector2(0, 2000)]
	), _balance)
	_state = _simulation._state
	_whale = Whale.new()
	_whale.id = -1
	_whale.position = PLACE
	_whale.home = PLACE
	_whale.phase_left = 1000.0
	_state.whales[_whale.id] = _whale
	_ship = _state.add_ship(FRENCH_ID, PLACE + Vector2(0, 20))


func test_an_ordered_ship_comes_closer_and_fires() -> void:
	_ship.position = PLACE + Vector2(0, 70)
	assert_str(_attack([_ship])).is_empty()
	_simulation.advance(1.0)
	assert_int(_view(FRENCH_ID).ships[_ship.id].attack_target_id).is_equal(_whale.id)
	assert_int(_volleys(FRENCH_ID)).is_equal(0)
	_balance.whale_hull = 1000.0
	_simulation.advance(30.0)
	assert_int(_volleys(FRENCH_ID)).is_greater(1)
	assert_float(_whale.wounds).is_greater(0.0)
	assert_float(_ship.position.distance_to(_whale.position)).is_less(
		_balance.gun_reach_of(_ship)
	)


func test_at_will_it_fires_on_a_whale_in_reach_without_order() -> void:
	_simulation.advance(1.0)
	assert_int(_volleys(FRENCH_ID)).is_equal(1)
	assert_bool(_ship.has_destination).is_false()


func test_the_other_stances_hold_their_fire() -> void:
	_simulation.submit(FRENCH_ID, FireStanceSystem.set_order([_ship.id], FireStance.ON_COMMAND))
	_simulation.advance(6.0)
	assert_int(_volleys(FRENCH_ID)).is_equal(0)
	assert_str(_simulation.submit(FRENCH_ID, FireStanceSystem.fire_order([_ship.id]))).is_empty()
	_simulation.advance(6.0)
	assert_int(_volleys(FRENCH_ID)).is_equal(1)
	_simulation.submit(FRENCH_ID, FireStanceSystem.set_order([_ship.id], FireStance.HOLD))
	_attack([_ship])
	_simulation.advance(12.0)
	assert_int(_volleys(FRENCH_ID)).is_equal(0)


## Mesuré en tirant : un boulet sur six touche, au lieu d'un sur deux.
func test_a_whale_is_three_times_harder_to_hit() -> void:
	_balance.gun_reload_time = Simulation.STEP
	_balance.whale_hull = INF
	_balance.whale_speed = 0.0
	_state.dice.seed = 3
	assert_float(_balance.whale_shot_chance(_ship, 20.0)).is_equal_approx(0.5 / 3.0, 0.001)
	_simulation.advance(20.0)
	var hits: int = 0
	var balls: int = 0
	for event: MatchEvent in _simulation.take_events(FRENCH_ID):
		if event.type == BroadsideSystem.LANDED:
			hits += (event.data["hits"] as PackedByteArray).count(1)
			balls += (event.data["hits"] as PackedByteArray).size()
	assert_int(balls).is_greater(1500)
	assert_float(hits / float(balls)).is_equal_approx(0.5 / 3.0, 0.03)


func test_a_whale_killed_by_guns_gives_nothing() -> void:
	_balance.whale_hull = 0.5
	_attack([_ship])
	_simulation.advance(60.0)
	assert_bool(_state.whales.has(_whale.id)).is_false()
	assert_array(_state.whales_away).is_empty()
	assert_array(_ship.hold).is_empty()
	assert_int(_ship.experience).is_equal(0)
	assert_int(_state.players[FRENCH_ID].score).is_equal(0)
	assert_object(_ship.flensing).is_null()
	assert_int(_ship.attack_target_id).is_equal(0)
	assert_int(_count(_simulation.take_events(FRENCH_ID), WhalingSystem.KILLED)).is_equal(1)
	assert_int(_count(_simulation.take_events(PIRATE_ID), WhalingSystem.KILLED)).is_equal(0)


## Même quand un baleinier du joueur, qui la traque, la suit encore sous l'eau.
func test_a_whale_under_water_cannot_be_aimed_at() -> void:
	_attack([_ship])
	_whale.is_under = true
	_add_whaler(FRENCH_ID).hunt_target_id = _whale.id
	assert_str(_attack([_ship])).contains("plongé")
	_simulation.advance(6.0)
	assert_int(_volleys(FRENCH_ID)).is_equal(0)
	assert_int(_ship.attack_target_id).is_equal(0)


func test_an_enemy_ship_comes_first_unless_the_whale_is_ordered() -> void:
	_balance.whale_hull = 1000.0
	var enemy: Ship = _state.add_ship(PIRATE_ID, _ship.position + Vector2(5, -30))
	enemy.fire_stance = FireStance.HOLD
	_simulation.advance(1.0)
	assert_array(_targets(FRENCH_ID)).is_equal([enemy.id])
	_attack([_ship])
	_simulation.advance(5.0)
	assert_array(_targets(FRENCH_ID)).is_equal([_whale.id])


## La chasse au harpon ne change pas.
func test_the_whale_of_an_own_whaler_is_spared_and_whalers_never_shoot() -> void:
	var whaler: Ship = _add_whaler(FRENCH_ID)
	whaler.hunt_target_id = _whale.id
	_simulation.advance(6.0)
	assert_int(_volleys(FRENCH_ID)).is_equal(0)
	assert_int(whaler.hunt_target_id).is_equal(_whale.id)
	assert_str(_attack([whaler])).contains("harpon")
	assert_str(_attack([_ship, whaler])).is_empty()
	assert_int(whaler.hunt_target_id).is_equal(_whale.id)
	assert_int(whaler.attack_target_id).is_equal(0)
	_simulation.advance(1.0)
	assert_int(_volleys(FRENCH_ID)).is_equal(1)


func test_neutral_ships_and_absent_players_leave_whales_alone() -> void:
	_simulation.set_absent(FRENCH_ID, true)
	var neutral: Ship = _state.add_ship(Neutral.CONVOY, PLACE + Vector2(0, -20))
	_simulation.advance(6.0)
	assert_float(_ship.larboard_reload + _ship.starboard_reload).is_equal(0.0)
	assert_float(neutral.larboard_reload + neutral.starboard_reload).is_equal(0.0)


## Le chasseur le sait, ses baleinières rentrent et il peut repartir en chasse.
func test_a_whale_killed_under_the_harpoon_frees_its_hunter() -> void:
	var whaler: Ship = _add_whaler(PIRATE_ID)
	whaler.fire_stance = FireStance.HOLD
	whaler.hunt_target_id = _whale.id
	assert_str(
		_simulation.submit(PIRATE_ID, WhalingSystem.launch_order([whaler.id]))
	).is_empty()
	_balance.whale_hull = 0.0
	_attack([_ship])
	_simulation.advance(1.0)
	assert_bool(_state.whales.has(_whale.id)).is_false()
	assert_int(whaler.hunt_target_id).is_equal(0)
	assert_int(whaler.ready_boats(_balance)).is_equal(_balance.whaleboats)
	assert_int(_count(_simulation.take_events(PIRATE_ID), WhalingSystem.KILLED)).is_equal(1)


## Un joueur voit la baleine mais pas le baleinier caché qui la chasse : pour lui elle a
## plongé, et rien ne doit dire qu'on tire sur elle.
func test_shots_never_betray_a_hidden_hunter() -> void:
	var whaler: Ship = _add_whaler(FRENCH_ID)
	whaler.hunt_target_id = _whale.id
	_whale.hunter_id = whaler.id
	_whale.boats = 2
	# Le guetteur voit la baleine, ni le baleinier ni le tireur.
	var watcher: Ship = _state.add_ship(PIRATE_ID, FAR)
	watcher.fire_stance = FireStance.HOLD
	for distance: int in range(20, 400, 2):
		watcher.position = PLACE + Vector2(0, -distance)
		if FogOfWar.sees(_state, PIRATE_ID, PLACE) and not (
			FogOfWar.sees_ship(_state, PIRATE_ID, whaler)
			or FogOfWar.sees_ship(_state, PIRATE_ID, _ship)
		):
			break
	assert_bool(FogOfWar.sees(_state, PIRATE_ID, PLACE)).is_true()
	assert_bool(FogOfWar.sees_ship(_state, PIRATE_ID, whaler)).is_false()
	_attack([_ship])
	_simulation.advance(Simulation.STEP)
	assert_int(_volleys(FRENCH_ID)).is_equal(1)
	assert_array(_simulation.take_events(PIRATE_ID)).is_empty()
	assert_str(_simulation.submit(
		PIRATE_ID, AttackSystem.attack_order([watcher.id], _whale.id)
	)).contains("plongé")


func _add_whaler(player_id: int) -> Ship:
	return _state.add_ship(player_id, PLACE + Vector2(0, 22) + Vector2(12, 0), 0.0, ShipClass.WHALER)


func _attack(ships: Array[Ship]) -> String:
	var ids: Array[int] = []
	for ship: Ship in ships:
		ids.append(ship.id)
	return _simulation.submit(FRENCH_ID, AttackSystem.attack_order(ids, _whale.id))


func _targets(player_id: int) -> Array[int]:
	var ids: Array[int] = []
	for event: MatchEvent in _simulation.take_events(player_id):
		if event.type == BroadsideSystem.LANDED:
			ids.append(event.data["target_id"])
	return ids


func _volleys(player_id: int) -> int:
	return _targets(player_id).size()


func _count(events: Array[MatchEvent], type: StringName) -> int:
	return events.filter(func(event: MatchEvent) -> bool: return event.type == type).size()


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())
