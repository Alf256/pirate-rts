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


func test_a_field_cannon_shapes_the_ground() -> void:
	_state.add_soldiers(FRENCH_ID, FIELD, SoldiersWeapon.CANNON)
	_state.add_soldiers(PIRATE_ID, FIELD + Vector2(18, 0), SoldiersWeapon.SABRE)
	_simulation.advance(1.0)
	var events: Array[MatchEvent] = _simulation.take_events(FRENCH_ID)
	var struck: Array[MatchEvent] = events.filter(func(event: MatchEvent) -> bool:
		return event.type == GroundSystem.STRUCK
	)
	assert_array(struck).has_size(1)
	var place: Vector2 = struck[0].data["position"]
	assert_float(place.distance_to(FIELD + Vector2(18, 0))).is_less_equal(_balance.cannon_scatter)
	var seen: ShapedGround = _seen_in(events)
	assert_float(seen.rise_at(place)).is_less(-0.15)
	assert_float(seen.rise_at(place)).is_equal_approx(_state.ground.rise_at(place), 0.02)


func test_one_ball_leaves_a_slight_hollow_and_each_other_one_digs_deeper_and_wider() -> void:
	var depths: Array[float] = []
	var widths: Array[int] = []
	for shot: int in 40:
		GroundSystem.strike(_state, FIELD - Vector2(50, 0), FIELD)
		if shot in [0, 4, 39]:
			depths.append(-_state.ground.rise_at(FIELD))
			widths.append(range(60).filter(func(step: int) -> bool:
				return _state.ground.rise_at(FIELD + Vector2(0, step * 0.1)) < -0.03
			).size())
	assert_float(depths[0]).is_between(0.15, 0.3)
	assert_float(depths[1]).is_greater(depths[0] * 2.0)
	assert_float(depths[2]).is_between(depths[1], _balance.deepest_hole)
	assert_int(widths[2]).is_greater(widths[0])


func test_earth_is_thrown_around_mostly_ahead_of_the_ball() -> void:
	GroundSystem.strike(_state, FIELD - Vector2(50, 0), FIELD)
	var ahead: float = 0.0
	var behind: float = 0.0
	var sum: float = 0.0
	for column: int in range(-12, 13):
		for row: int in range(-12, 13):
			var rise: float = _state.ground.rise_at(FIELD + Vector2(column, row) * 0.25)
			sum += rise
			if rise > 0.0:
				ahead += rise if column > 0 else 0.0
				behind += rise if column < 0 else 0.0
	assert_float(ahead).is_greater(behind * 1.5)
	# Rien ne se crée : il manque un peu de terre, dispersée.
	assert_float(sum).is_less(0.0)


func test_no_slope_is_too_steep() -> void:
	for shot: int in 30:
		GroundSystem.strike(_state, FIELD - Vector2(50, 0), FIELD)
	for column: int in range(-15, 15):
		var place: Vector2 = FIELD + Vector2(column * ShapedGround.CELL, 0)
		assert_float(absf(
			_state.ground.rise_at(place) - _state.ground.rise_at(place + Vector2(ShapedGround.CELL, 0))
		)).is_less(ShapedGround.STEEPEST * 1.6)


func test_nobody_learns_of_a_hole_or_its_trees_before_seeing_it() -> void:
	var tree: int = _hidden_tree()
	var place: Vector2 = _state.map.forest().position_of(tree)
	GroundSystem.strike(_state, place, place)
	assert_bool(_state.felled.has(tree)).is_true()
	_simulation.advance(2.0)
	for player_id: int in [FRENCH_ID, PIRATE_ID]:
		assert_array(_simulation.take_events(player_id).filter(func(event: MatchEvent) -> bool:
			return event.type in [
				GroundSystem.STRUCK, GroundSystem.SHAPED, Woodcutting.FELLED, RegrowthSystem.GROWN,
			]
		)).is_empty()
	# Un joueur de retour ne l'apprend pas non plus.
	_simulation.set_absent(FRENCH_ID, true)
	_simulation.set_absent(FRENCH_ID, false)
	assert_array(_trees_in(_simulation.take_events(FRENCH_ID))).not_contains([tree])
	# Il y va : il voit le trou et l'arbre à terre.
	_state.add_soldiers(FRENCH_ID, place + Vector2(8, 0), SoldiersWeapon.MUSKET)
	_simulation.advance(2.0)
	var events: Array[MatchEvent] = _simulation.take_events(FRENCH_ID)
	assert_array(_trees_in(events)).contains([tree])
	assert_float(_seen_in(events).rise_at(place)).is_less(-0.1)
	assert_bool(events.any(func(event: MatchEvent) -> bool: return event.type == GroundSystem.STRUCK)).is_false()


func test_a_returning_player_gets_the_ground_he_knew() -> void:
	_state.add_soldiers(FRENCH_ID, FIELD, SoldiersWeapon.MUSKET)
	GroundSystem.strike(_state, Vector2.ZERO, FIELD)
	_simulation.take_events(FRENCH_ID)
	_simulation.set_absent(FRENCH_ID, true)
	_simulation.set_absent(FRENCH_ID, false)
	assert_float(_seen_in(_simulation.take_events(FRENCH_ID)).rise_at(FIELD)).is_less(-0.1)
	assert_int(_seen_in(_simulation.take_events(PIRATE_ID)).size()).is_equal(0)


func test_nothing_is_dug_in_the_sea_nor_at_a_port() -> void:
	GroundSystem.strike(_state, Vector2.ZERO, Vector2(-300, 100))
	GroundSystem.strike(_state, Vector2.ZERO, _state.ports_of(FRENCH_ID)[0].position)
	assert_int(_state.ground.size()).is_equal(0)


func test_building_there_levels_the_ground() -> void:
	GroundSystem.strike(_state, Vector2.ZERO, FIELD)
	_state.ports_of(FRENCH_ID)[0].add_building(Building.TOWER, FIELD)
	_simulation.advance(1.0)
	assert_float(_state.ground.rise_at(FIELD)).is_equal(0.0)


## Hors de vue de tous.
func _hidden_tree() -> int:
	var forest: Forest = _state.map.forest()
	for tree: int in forest.near(Vector2.ZERO, 180.0):
		if FogOfWar.witnesses(_state, [forest.position_of(tree)], []).is_empty():
			return tree
	return -1


## Le sol que ces annonces décrivent.
func _seen_in(events: Array[MatchEvent]) -> ShapedGround:
	var seen := ShapedGround.new()
	for event: MatchEvent in events:
		if event.type == GroundSystem.SHAPED:
			seen.unpack(event.data["patch"] as Vector2i, event.data["heights"] as PackedByteArray)
	return seen


func _trees_in(events: Array[MatchEvent]) -> Array:
	var trees: Array = []
	for event: MatchEvent in events:
		if event.data.has(Woodcutting.TREES):
			trees.append_array(Array(event.data[Woodcutting.TREES] as PackedInt32Array))
	return trees
