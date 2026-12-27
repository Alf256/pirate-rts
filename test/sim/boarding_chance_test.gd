extends GdUnitTestSuite
## Chance d'un abordage : ce qui la fait monter ou baisser, et ce que coûte un échec.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const SPANISH_ID: int = 3
const TRIES: int = 600

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _raider: Ship
var _target: Ship


func before_test() -> void:
	_balance = Balance.new()
	_balance.shot_damage = 0.0
	_balance.port_cannon_damage = 0.0
	_balance.port_repair_per_second = 0.0
	_balance.boat_hit_chance = 0.0
	_balance.ship_vision = 200.0
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE, Faction.SPANISH],
		[Vector2(0, 5), Vector2.ZERO, Vector2(0, -2000)], 1000,
		SeaMap.open_sea(), [Vector2(-1500, 0), Vector2(-1500, 900), Vector2(-1500, -900)]
	), _balance)
	_state = _simulation._state
	_state.dice.seed = 5
	_target = _state.ships[1]
	_raider = _state.ships[2]
	_target.is_flagship = false
	_target.hull = 20.0


func test_the_chance_follows_the_levels() -> void:
	for levels: Array in [[1, 1, 0.65], [3, 1, 0.85], [1, 3, 0.45], [2, 2, 0.65]]:
		_raider.level = levels[0]
		_target.level = levels[1]
		assert_float(_chance(Faction.PIRATE)).is_equal_approx(levels[2], 0.001)
	_raider.level = 1
	_target.level = 1
	assert_float(_chance(Faction.FRENCH)).is_equal_approx(0.5, 0.001)
	_raider.ship_class = ShipClass.WHALER
	assert_float(_chance(Faction.FRENCH)).is_equal_approx(0.35, 0.001)
	assert_float(_chance(Faction.PIRATE)).is_equal_approx(0.5, 0.001)


func test_grapnels_hooks_and_a_rested_crew_add_to_it() -> void:
	var usual: float = _chance(Faction.FRENCH)
	_raider.modules = [ShipModule.GRAPNELS]
	assert_float(_chance(Faction.FRENCH) - usual).is_equal_approx(0.1, 0.001)
	_raider.modules = []
	for level: int in [1, 5]:
		_raider.crew_rest = level
		assert_float(_chance(Faction.FRENCH) - usual).is_equal_approx(
			_balance.tavern_boarding_chance[level - 1], 0.001
		)
	_raider.crew_rest = 0
	_balance.skills[PIRATE_ID] = [&"boarding_hooks"]
	assert_float(_chance(Faction.FRENCH) - usual).is_equal_approx(0.1, 0.001)


func test_nothing_is_ever_certain() -> void:
	_raider.level = 7
	_raider.modules = [ShipModule.GRAPNELS]
	assert_float(_chance(Faction.PIRATE)).is_equal(_balance.boarding_chance_max)
	_raider.modules = []
	_raider.level = 1
	_target.level = 7
	assert_float(_chance(Faction.FRENCH)).is_equal(_balance.boarding_chance_min)


## La part de prises suit la chance affichée au client.
func test_captures_follow_the_shown_chance() -> void:
	_balance.boarding_time = Simulation.STEP
	_balance.boarding_retry_time = 0.0
	_raider.level = 2
	_target.level = 3
	var view: PlayerView = PlayerView.from_dict(_simulation.view_for(PIRATE_ID).to_dict())
	var shown: float = view.balance().boarding_chance(
		view.ships[_raider.id], Faction.PIRATE, view.ships[_target.id]
	)
	assert_float(shown).is_equal_approx(0.55, 0.001)
	var taken: int = 0
	for _try: int in TRIES:
		_raider.level = 2
		_raider.experience = 0
		_board()
		_simulation.advance(Simulation.STEP)
		taken += int(_target.owner_id == PIRATE_ID)
		_target.owner_id = FRENCH_ID
		# Une partie gagnée refuserait la suite.
		_state.players[PIRATE_ID].score = 0
	assert_float(taken / float(TRIES)).is_equal_approx(shown, 0.07)


func test_a_repelled_crew_waits_then_tries_again() -> void:
	_never()
	_board()
	_simulation.advance(_balance.boarding_time_of(_raider) + 0.2)
	assert_int(_target.owner_id).is_equal(FRENCH_ID)
	assert_float(_raider.boarding_wait).is_between(14.0, 15.0)
	assert_float(_target.boarding_progress).is_equal(0.0)
	# Même collé à sa cible, et même avec un ordre répété, il attend.
	TestBalance.sure_boarding(_balance)
	_board()
	_simulation.advance(_balance.boarding_retry_time - 1.0)
	assert_int(_target.owner_id).is_equal(FRENCH_ID)
	_simulation.advance(20.0)
	assert_int(_target.owner_id).is_equal(PIRATE_ID)


func test_a_failure_gives_nothing_and_keeps_the_crew_rested() -> void:
	_never()
	_raider.crew_rest = 2
	_board()
	_simulation.advance(_balance.boarding_time_of(_raider) + 0.2)
	assert_int(_state.players[PIRATE_ID].score).is_equal(0)
	assert_int(_raider.experience).is_equal(0)
	assert_int(_raider.crew_rest).is_equal(2)
	assert_float(_target.hull).is_equal(20.0)


func test_whaleboats_come_back_unharmed() -> void:
	_never()
	_raider.ship_class = ShipClass.WHALER
	_raider.position = Vector2(0, -20)
	_board()
	_simulation.advance(_balance.whaleboat_time + _balance.boarding_time + 0.5)
	assert_float(_raider.boarding_wait).is_greater(0.0)
	assert_int(_raider.boats_out).is_equal(0)
	assert_int(_raider.ready_boats(_balance)).is_equal(_balance.whaleboats)


## Chacun apprend l'échec, mais seul celui qui aborde lit sa chance, qui trahirait son équipage.
func test_both_sides_learn_of_a_failure() -> void:
	_never()
	_board()
	_simulation.advance(_balance.boarding_time_of(_raider) + 0.2)
	var own: Array[MatchEvent] = _failures(PIRATE_ID)
	assert_int(own.size()).is_equal(1)
	assert_float(own[0].data["chance"]).is_equal(0.0)
	var other: Array[MatchEvent] = _failures(FRENCH_ID)
	assert_int(other.size()).is_equal(1)
	assert_bool(other[0].data.has("chance")).is_false()
	assert_array(_failures(SPANISH_ID)).is_empty()
	assert_bool(_raider.to_dict(false).has("boarding_wait")).is_false()


func _never() -> void:
	_balance.boarding_chance_min = 0.0
	_balance.boarding_chance_max = 0.0


func _chance(faction: int) -> float:
	return _balance.boarding_chance(_raider, faction, _target)


func _board() -> void:
	assert_str(_simulation.submit(
		PIRATE_ID, BoardingSystem.board_order([_raider.id], _target.id)
	)).is_empty()


func _failures(player_id: int) -> Array[MatchEvent]:
	var found: Array[MatchEvent] = []
	for event: MatchEvent in _simulation.take_events(player_id):
		if event.type == BoardingSystem.FAILED:
			found.append(event)
	return found
