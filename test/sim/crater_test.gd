extends GdUnitTestSuite
## Les boulets creusent la terre et brisent les arbres ; seuls ceux qui voient la place le
## savent. Le joueur 1 est français, le 2 pirate.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const LAND: PackedVector2Array = [
	Vector2(-200, -200), Vector2(200, -200), Vector2(200, 200), Vector2(-200, 200),
]
const FIELD := Vector2(-60, 60)

var _balance: Balance
var _simulation: Simulation
var _state: Match


func before_test() -> void:
	_balance = Balance.new()
	_balance.storm_count = 0
	var map := SeaMap.new()
	map.bounds = Rect2(-400, -400, 800, 800)
	map.islands = [LAND]
	_simulation = TestFleet.without_flagships(Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(-350, 0), Vector2(350, 0)],
		1000, map, [Vector2(-200, 0), Vector2(200, 0)]
	), _balance))
	_state = _simulation._state


func test_a_field_cannon_digs_the_ground_and_breaks_trees() -> void:
	_state.add_soldiers(FRENCH_ID, FIELD, SoldiersWeapon.CANNON)
	_state.add_soldiers(PIRATE_ID, FIELD + Vector2(18, 0), SoldiersWeapon.SABRE)
	_simulation.advance(1.0)
	assert_int(_state.craters.size()).is_equal(1)
	var events: Array[MatchEvent] = _craters_told(FRENCH_ID)
	assert_array(events).has_size(1)
	assert_bool(events[0].data["is_fresh"]).is_true()
	assert_vector(events[0].data["position"]).is_equal_approx(
		FIELD + Vector2(18, 0), Vector2.ONE * _balance.cannon_scatter
	)


func test_a_second_ball_in_the_same_hole_makes_it_wider_up_to_a_limit() -> void:
	for shot: int in 20:
		CraterSystem.strike(_state, FIELD)
	assert_int(_state.craters.size()).is_equal(1)
	assert_float(_crater().radius).is_equal(_balance.crater_max_radius)


func test_nobody_learns_of_a_crater_or_its_trees_before_seeing_it() -> void:
	var tree: int = _some_tree()
	CraterSystem.strike(_state, _state.map.forest().position_of(tree))
	assert_bool(_state.felled.has(tree)).is_true()
	_simulation.advance(2.0)
	for player_id: int in [FRENCH_ID, PIRATE_ID]:
		var told: Array[MatchEvent] = _simulation.take_events(player_id)
		assert_array(told.filter(func(event: MatchEvent) -> bool:
			return event.type in [CraterSystem.MADE, Woodcutting.FELLED, RegrowthSystem.GROWN]
		)).is_empty()
	# Un joueur de retour ne l'apprend pas non plus.
	_simulation.set_absent(FRENCH_ID, true)
	_simulation.set_absent(FRENCH_ID, false)
	assert_array(_trees_told(FRENCH_ID)).not_contains([tree])
	# Il y va : il voit le trou et l'arbre à terre.
	_state.add_soldiers(FRENCH_ID, _crater().position + Vector2(8, 0), SoldiersWeapon.MUSKET)
	_simulation.advance(2.0)
	var seen: Array[MatchEvent] = _craters_told(FRENCH_ID)
	assert_array(seen).has_size(1)
	assert_bool(seen[0].data["is_fresh"]).is_false()
	assert_array(Array(seen[0].data[Woodcutting.TREES] as PackedInt32Array)).contains([tree])


func test_a_returning_player_gets_his_known_craters_back() -> void:
	_state.add_soldiers(FRENCH_ID, FIELD, SoldiersWeapon.MUSKET)
	CraterSystem.strike(_state, FIELD)
	assert_array(_craters_told(FRENCH_ID)).has_size(1)
	_simulation.set_absent(FRENCH_ID, true)
	_simulation.set_absent(FRENCH_ID, false)
	assert_array(_craters_told(FRENCH_ID)).has_size(1)
	assert_array(_craters_told(PIRATE_ID)).is_empty()


func test_no_crater_in_the_sea_nor_at_a_port() -> void:
	CraterSystem.strike(_state, Vector2(-300, 100))
	CraterSystem.strike(_state, _state.ports_of(FRENCH_ID)[0].position)
	assert_dict(_state.craters).is_empty()


func test_an_old_crater_fills_up() -> void:
	_balance.crater_life = 5.0
	_state.add_soldiers(FRENCH_ID, FIELD, SoldiersWeapon.MUSKET)
	CraterSystem.strike(_state, FIELD)
	_simulation.advance(8.0)
	assert_array(_simulation.take_events(FRENCH_ID).filter(func(event: MatchEvent) -> bool:
		return event.type == CraterSystem.FILLED
	)).has_size(1)


func test_there_is_a_limit_to_the_number_of_craters() -> void:
	_balance.crater_limit = 3
	for shot: int in 6:
		CraterSystem.strike(_state, FIELD + Vector2(shot * 8.0, 0))
	assert_int(_state.craters.values().filter(func(crater: Crater) -> bool:
		return not crater.is_filled
	).size()).is_less_equal(3)


func _crater() -> Crater:
	return _state.craters.values()[0]


## Hors de vue de tous.
func _some_tree() -> int:
	var forest: Forest = _state.map.forest()
	for tree: int in forest.near(Vector2.ZERO, 180.0):
		if FogOfWar.witnesses(_state, [forest.position_of(tree)], []).is_empty():
			return tree
	return -1


func _craters_told(player_id: int) -> Array[MatchEvent]:
	return _simulation.take_events(player_id).filter(func(event: MatchEvent) -> bool:
		return event.type == CraterSystem.MADE
	)


func _trees_told(player_id: int) -> Array:
	var trees: Array = []
	for event: MatchEvent in _simulation.take_events(player_id):
		if event.data.has(Woodcutting.TREES):
			trees.append_array(Array(event.data[Woodcutting.TREES] as PackedInt32Array))
	return trees
