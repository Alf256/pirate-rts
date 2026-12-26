extends GdUnitTestSuite
## Traces des baleines : rythme de chaque race, retard, brouillard et tempêtes.

const FRENCH_ID: int = 1
const PLACE := Vector2(600, 0)

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _watcher: Ship


func before_test() -> void:
	_balance = Balance.new()
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2.ZERO, Vector2(0, 1960)], 1000,
		SeaMap.open_sea(), [Vector2(-900, 0), Vector2(0, 2000)]
	), _balance)
	_state = _simulation._state
	_watcher = _state.add_ship(FRENCH_ID, PLACE + Vector2(0, 30))


func test_each_breed_has_its_own_rhythm() -> void:
	var rounds: Dictionary[int, int] = {}
	var blows: Dictionary[int, int] = {}
	for breed: int in WhaleBreed.ALL:
		_add_whale(breed)
		_simulation.advance(40.0)
		rounds[breed] = _seen().filter(func(trail: WhaleTrail) -> bool: return not trail.is_blow).size()
		blows[breed] = _seen().size() - rounds[breed]
		for trail: WhaleTrail in _seen():
			assert_int(trail.breed).is_equal(breed)
		_state.whales.clear()
		_state.whale_trails.clear()
		_simulation.advance(0.1)
	assert_int(rounds[WhaleBreed.HUMPBACK]).is_greater(rounds[WhaleBreed.SPERM])
	assert_int(rounds[WhaleBreed.SPERM]).is_greater(rounds[WhaleBreed.BLUE])
	assert_int(rounds[WhaleBreed.BLUE]).is_greater(1)
	assert_int(blows[WhaleBreed.SPERM]).is_greater(blows[WhaleBreed.HUMPBACK])
	assert_int(blows[WhaleBreed.HUMPBACK]).is_greater(blows[WhaleBreed.BLUE])
	assert_int(blows[WhaleBreed.BLUE]).is_greater(0)


## Une marque apparaît toujours derrière la baleine.
func test_a_mark_never_tells_where_the_whale_is() -> void:
	var whale: Whale = _add_whale(WhaleBreed.HUMPBACK)
	var count: int = 0
	for _step: int in 600:
		_simulation.advance(0.1)
		for trail: WhaleTrail in _seen():
			if trail.freshness > 0.99:
				count += 1
				assert_float(trail.position.distance_to(whale.position)).is_greater(12.0)
	assert_int(count).is_greater(10)


func test_a_sperm_whale_leaves_nothing_under_water_but_others_do() -> void:
	for breed: int in WhaleBreed.ALL:
		var whale: Whale = _add_whale(breed)
		whale.is_under = true
		_simulation.advance(30.0)
		assert_bool(_state.whale_trails.is_empty()).is_equal(breed == WhaleBreed.SPERM)
		assert_bool(_state.whale_trails.any(
			func(trail: WhaleTrail) -> bool: return trail.is_blow
		)).is_false()
		_state.whales.clear()
		_state.whale_trails.clear()
		_simulation.advance(0.1)


func test_a_hunted_whale_leaves_no_new_mark() -> void:
	var whale: Whale = _add_whale(WhaleBreed.HUMPBACK)
	var system := WhaleTrailSystem.new()
	whale.hunter_id = _watcher.id
	for _step: int in 40:
		whale.position.x += 1.0
		system.tick(_state, 1.0)
	assert_array(_state.whale_trails).is_empty()


func test_only_the_marks_in_sight_are_sent() -> void:
	_add_whale(WhaleBreed.HUMPBACK)
	_simulation.advance(30.0)
	assert_array(_seen()).is_not_empty()
	var sent: Dictionary = _simulation.view_for(FRENCH_ID).to_dict()
	assert_int((sent["whale_trails"] as PackedByteArray).size()).is_equal(
		_state.whale_trails.size() * WhaleTrail.BYTES
	)
	_watcher.position = PLACE + Vector2(0, _balance.ship_vision + 60.0)
	assert_array(_seen()).is_empty()
	assert_array(_state.whale_trails).is_not_empty()


func test_marks_fade_away_and_a_storm_erases_them() -> void:
	_add_whale(WhaleBreed.HUMPBACK)
	_simulation.advance(30.0)
	_state.whales.clear()
	assert_array(_state.whale_trails).is_not_empty()
	var storm := Storm.new()
	storm.id = 1
	storm.radius = 200.0
	storm.position = PLACE
	storm.time_left = 100.0
	_state.storms[1] = storm
	_simulation.advance(0.1)
	assert_array(_state.whale_trails).is_empty()
	_state.storms.clear()
	_add_whale(WhaleBreed.HUMPBACK)
	_simulation.advance(30.0)
	_state.whales.clear()
	_simulation.advance(_balance.whale_trail_duration + 1.0)
	assert_array(_state.whale_trails).is_empty()


func test_the_client_receives_what_the_host_sees() -> void:
	var trail := WhaleTrail.new()
	trail.position = Vector2(-312.4, 87.3)
	trail.heading = 2.0
	trail.breed = WhaleBreed.SPERM
	trail.is_blow = true
	trail.freshness = 0.4
	var received: WhaleTrail = WhaleTrail.unpack(WhaleTrail.pack([trail]))[0]
	assert_vector(received.position).is_equal_approx(trail.position, Vector2(0.06, 0.06))
	assert_float(received.heading).is_equal_approx(2.0, 0.02)
	assert_int(received.breed).is_equal(WhaleBreed.SPERM)
	assert_bool(received.is_blow).is_true()
	assert_float(received.freshness).is_equal_approx(0.4, 0.003)


## Elle reste en surface : le hasard des plongées fausserait les tests.
func _add_whale(breed: int) -> Whale:
	var whale := Whale.new()
	whale.id = -1
	whale.breed = breed
	whale.position = PLACE
	whale.home = PLACE
	whale.phase_left = 1000.0
	_state.whales[whale.id] = whale
	return whale


func _seen() -> Array[WhaleTrail]:
	return PlayerView.from_dict(_simulation.view_for(FRENCH_ID).to_dict()).whale_trails
