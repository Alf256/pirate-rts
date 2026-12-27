extends GdUnitTestSuite
## Expérience et niveaux des navires.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const FRENCH_SHIP: int = 1
const PIRATE_SHIP: int = 2

var _balance: Balance


func before_test() -> void:
	_balance = TestBalance.sure_boarding(Balance.new())
	_balance.port_cannon_damage = 0.0
	_balance.port_repair_per_second = 0.0
	_balance.ship_vision = 9000.0  # Le brouillard est testé à part.


func test_levels_follow_the_thresholds() -> void:
	var ship := Ship.new()
	var levels: Array[int] = []
	for gained: int in _balance.ship_level_experience[-1] + 1:
		levels.append(ship.level)
		ship.gain_experience(_balance)
	levels.append(ship.level)
	for experience: int in levels.size():
		var expected: int = 1
		for threshold: int in _balance.ship_level_experience:
			expected += int(experience >= threshold)
		assert_int(levels[experience]).is_equal(expected)
	assert_int(ship.level).is_equal(_balance.ship_level_experience.size() + 1)


func test_each_level_makes_the_ship_faster() -> void:
	_balance.gun_weight = 0.0  # Testé dans gunsmith_test.
	var previous: float = 0.0
	for level: int in [1, 2, 3]:
		var simulation: Simulation = _simulation(Vector2(300, 0), Vector2(0, 900))
		_give_level(simulation, FRENCH_SHIP, level)
		simulation.submit(FRENCH_ID, MovementSystem.move_order([FRENCH_SHIP], Vector2(1300, 0)))
		simulation.advance(1.0)
		var before: Vector2 = _ship(simulation, FRENCH_SHIP).position
		simulation.advance(10.0)
		var speed: float = _ship(simulation, FRENCH_SHIP).position.distance_to(before) / 10.0
		assert_float(speed).is_equal_approx(
			_balance.ship_speed * (1.0 + _balance.ship_speed_per_level * (level - 1)), 0.01
		)
		assert_float(speed).is_greater(previous)
		previous = speed


func test_merchant_learns_by_exporting_and_keeps_it_during_the_voyage() -> void:
	var edge: float = SeaMap.open_sea().europe_edge_x()
	var simulation: Simulation = _simulation(Vector2(edge - 30.0, 0), Vector2(0, 900))
	_ship_state(simulation, FRENCH_SHIP).cargo = Goods.FURS
	_ship_state(simulation, FRENCH_SHIP).experience = _balance.ship_level_experience[0] - 1
	simulation.submit(FRENCH_ID, MovementSystem.move_order([FRENCH_SHIP], Vector2(edge, 0)))
	simulation.advance(5.0)
	var view: PlayerView = PlayerView.from_dict(simulation.view_for(FRENCH_ID).to_dict())
	assert_int(view.voyages[FRENCH_SHIP].ship.level).is_equal(2)
	simulation.advance(_balance.voyage_time)
	assert_int(_ship(simulation, FRENCH_SHIP).level).is_equal(2)
	assert_int(_ship(simulation, FRENCH_SHIP).experience).is_equal(
		_balance.ship_level_experience[0]
	)


func test_the_ship_that_sinks_an_enemy_learns() -> void:
	var simulation: Simulation = _simulation(Vector2(300, 0), Vector2(300, 30))
	_ship_state(simulation, PIRATE_SHIP).hull = 1.0
	TestBalance.sure_shots(_balance)
	simulation.advance(1.0)
	assert_int(_ship(simulation, FRENCH_SHIP).experience).is_equal(1)


func test_a_port_that_sinks_a_ship_gives_no_experience_to_a_ship() -> void:
	_balance.port_cannon_damage = _balance.max_hull
	_balance.shot_damage = 0.1
	var simulation: Simulation = _simulation(Vector2(20, 0), Vector2(20, 30))
	simulation.advance(1.0)
	assert_int(_ship(simulation, FRENCH_SHIP).experience).is_equal(0)


func test_pirate_learns_by_boarding_and_the_prize_keeps_its_level() -> void:
	var simulation: Simulation = _boarded(2)
	assert_int(_ship(simulation, PIRATE_SHIP).experience).is_equal(1)
	var prize: Ship = _ship(simulation, FRENCH_SHIP)
	assert_int(prize.owner_id).is_equal(PIRATE_ID)
	assert_int(prize.level).is_equal(2)
	assert_int(prize.experience).is_equal(_balance.ship_level_experience[0])


func test_boarding_teaches_even_when_the_prize_is_scuttled() -> void:
	_balance.tiers = [Balance.Tier.new(0, 1, 2)]
	var simulation: Simulation = _boarded(2)
	assert_bool(simulation.view_for(PIRATE_ID).ships.has(FRENCH_SHIP)).is_false()
	assert_int(_ship(simulation, PIRATE_SHIP).experience).is_equal(1)


func test_an_enemy_sees_the_level_but_not_the_experience() -> void:
	var simulation: Simulation = _simulation(Vector2(300, 0), Vector2(300, 30))
	_give_level(simulation, FRENCH_SHIP, 2)
	var seen: Ship = PlayerView.from_dict(
		simulation.view_for(PIRATE_ID).to_dict()
	).ships[FRENCH_SHIP]
	assert_int(seen.level).is_equal(2)
	assert_int(seen.experience).is_equal(0)


func test_a_new_ship_starts_from_nothing_after_a_loss() -> void:
	var simulation: Simulation = _simulation(Vector2(300, 0), Vector2(0, 900))
	_give_level(simulation, FRENCH_SHIP, 3)
	_ship_state(simulation, FRENCH_SHIP).hull = 0.0
	simulation.advance(1.0)
	var rescue: Ship = simulation.view_for(FRENCH_ID).own_ships()[0]
	assert_int(rescue.level).is_equal(1)
	assert_int(rescue.experience).is_equal(0)


func _boarded(level: int) -> Simulation:
	_balance.boarding_hull_ratio = 1.1
	_balance.shot_damage = 0.0
	var simulation: Simulation = _simulation(Vector2(300, 0), Vector2(300, 4))
	_give_level(simulation, FRENCH_SHIP, level)
	simulation.submit(PIRATE_ID, BoardingSystem.board_order([PIRATE_SHIP], FRENCH_SHIP))
	simulation.advance(_balance.boarding_time + 1.0)
	return simulation


func _give_level(simulation: Simulation, ship_id: int, level: int) -> void:
	while _ship_state(simulation, ship_id).level < level:
		_ship_state(simulation, ship_id).gain_experience(_balance)


func _ship_state(simulation: Simulation, ship_id: int) -> Ship:
	return simulation._state.ships[ship_id]


## Le navire tel que son propriétaire le voit.
func _ship(simulation: Simulation, ship_id: int) -> Ship:
	var owner_id: int = _ship_state(simulation, ship_id).owner_id
	return PlayerView.from_dict(simulation.view_for(owner_id).to_dict()).ships[ship_id]


func _simulation(french_ship: Vector2, pirate_ship: Vector2) -> Simulation:
	return TestFleet.without_flagships(Simulation.new(
		MatchConfig.create(
			[Faction.FRENCH, Faction.PIRATE],
			[french_ship, pirate_ship],
			_balance.target_score,
			SeaMap.open_sea(),
			[Vector2.ZERO, Vector2(0, 900)]
		),
		_balance
	))
