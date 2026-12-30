extends GdUnitTestSuite
## Les bûcherons d'une scierie : chacun abat un arbre de la cargaison, puis rentre.

const PLACE: Vector2 = Vector2(0, 30)
const FACTIONS: Array[int] = [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]
const STEP: float = 0.1

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _display: WoodcutterDisplay
var _seen: Callable
var _falling: FallingTree
var _falling_rank: int = Forest.NO_TREE


func test_each_tree_falls_under_the_axe_of_the_one_who_cuts_it() -> void:
	for faction: int in FACTIONS:
		_start(faction, TestBalance.endless_day())
		assert_array(_crew().felling()).contains_exactly_in_any_order(_trees())
		var felled: int = 0
		for step: int in ceili(_balance.sawmill_time * 2.0 / STEP):
			var standing: PackedInt32Array = _trees()
			var at_work: Array[int] = _crew().felling()
			var before: Array[Vector3] = _places()
			_advance()
			for tree: int in standing:
				if _state.felled.has(tree):
					felled += 1
					assert_array(at_work).override_failure_message(
						"camp %d : l'arbre %d tombe seul" % [faction, tree]
					).contains([tree])
			_check_no_jump(before)
		assert_int(felled).is_greater_equal(2 * _balance.trees_per_load - 1)


## Au moment du coup, le fer est dans le tronc.
func test_the_axe_bites_into_the_trunk() -> void:
	_start(Faction.FRENCH, TestBalance.endless_day())
	for step: int in 30:
		_crew()._process(STEP)
	var trees: Array[int] = _crew().trees()
	for index: int in trees.size():
		var figure: MeshInstance3D = _crew().figures()[index]
		var trunk: Vector2 = _state.map.forest().position_of(trees[index])
		var edge := Vector3(AxeStrokes.SIDE_EDGE.x, 0.0, AxeStrokes.SIDE_EDGE.y)
		assert_bool(figure.visible).is_true()
		assert_float(MapSpace.to_map(figure.global_transform * edge).distance_to(trunk)).is_less(0.03)
		assert_float(figure.get_instance_shader_parameter(&"work")).is_greater(0.95)


## L'arbre tombé, il l'ébranche paquet par paquet, puis rapporte une bille à la scierie.
func test_the_felled_tree_is_limbed_and_a_billet_carried_home() -> void:
	_start(Faction.FRENCH, TestBalance.endless_day())
	var fallen: FallingTree = _fell_first_tree()
	var limbed: LimbedTree = null
	var hanging: int = TreeParts.BUNCHES
	var billet: Billet = null
	for step: int in 700:
		var before: Array[Vector3] = _places()
		_advance()
		_check_no_jump(before)
		for child: Node in _crew().get_children():
			if child is LimbedTree and limbed == null:
				limbed = child
			elif child is Billet:
				billet = child
		if limbed != null and is_instance_valid(limbed) and hanging > 0:
			var left: int = range(limbed.bunch_count()).filter(limbed.is_hanging).size()
			assert_int(hanging - left).is_between(0, 1)
			hanging = left
			assert_object(billet).is_null()
		if billet != null:
			break
	assert_bool(fallen.is_queued_for_deletion()).is_true()
	assert_int(hanging).is_equal(0)
	assert_object(billet).is_not_null()
	for step: int in 400:
		_advance()
	assert_bool(billet.is_queued_for_deletion()).is_true()


func test_night_calls_them_away_from_a_felled_tree() -> void:
	_start(Faction.FRENCH, TestBalance.endless_day())
	_fell_first_tree()
	for step: int in 60:
		_advance()
	var view: PlayerView = _simulation.view_for(1)
	_crew().show_trees(view.fellings.get(PLACE, PackedInt32Array()), true)
	for step: int in 300:
		_crew()._process(STEP)
	assert_int(_shown()).is_equal(0)


## Hors de vue, rien ne dit qu'on y travaille.
func test_nothing_is_limbed_out_of_sight() -> void:
	_seen = func(_point: Vector2) -> bool: return false
	_start(Faction.FRENCH, TestBalance.endless_day())
	_fell_first_tree()
	for step: int in 60:
		_advance()
	assert_int(_shown()).is_equal(0)
	assert_int(_crew().get_children().filter(
		func(child: Node) -> bool: return child is LimbedTree or child is Billet
	).size()).is_equal(0)


func test_they_walk_home_at_dusk_and_come_back_to_the_same_trees() -> void:
	_start(Faction.FRENCH, Balance.new())
	while DayCycle.is_work_time(_balance, _state.time):
		_advance()
	var left: PackedInt32Array = _trees()
	for step: int in 300:
		var before: Array[Vector3] = _places()
		_advance()
		_check_no_jump(before)
	assert_int(_shown()).is_equal(0)
	assert_array(_crew().felling()).is_empty()
	while not DayCycle.is_work_time(_balance, _state.time):
		_simulation.advance(1.0)
	for step: int in 100:
		_advance()
	assert_array(_crew().felling()).contains_exactly_in_any_order(left)
	assert_int(_shown()).is_equal(left.size())


func test_nobody_shows_out_of_sight() -> void:
	_seen = func(_point: Vector2) -> bool: return false
	_start(Faction.FRENCH, TestBalance.endless_day())
	_advance()
	assert_int(_shown()).is_equal(0)


## Le sol monte vers les x : l'arbre est les pieds dans l'eau, le bûcheron non.
func test_they_keep_their_feet_dry() -> void:
	_start(Faction.FRENCH, TestBalance.endless_day())
	_crew()._ground = func(point: Vector2) -> float: return point.x
	for angle: int in 8:
		var aim: Vector2 = _crew()._side_of(Vector2.ZERO, Vector2.from_angle(angle * TAU / 8.0))
		assert_float((-aim * WoodcutterCrew.REACH).x).is_greater(WoodcutterCrew.DRY)


## Ils contournent la halle, même quand l'arbre est derrière.
func test_no_way_goes_through_the_sawmill() -> void:
	_start(Faction.FRENCH, TestBalance.endless_day())
	var crew: WoodcutterCrew = _crew()
	var wall: float = crew._gate.place.distance_to(PLACE)
	for turn: int in 24:
		var way: Array[Vector3] = crew._way_from(PLACE + Vector2.from_angle(turn * TAU / 24.0) * 12.0)
		for point: Vector3 in way.slice(0, way.size() - crew._indoors.size()):
			assert_float(MapSpace.to_map(point).distance_to(PLACE)).is_greater(wall * 0.9)


func test_they_leave_with_their_sawmill() -> void:
	_start(Faction.FRENCH, TestBalance.endless_day())
	var view: PlayerView = _simulation.view_for(1)
	view.own_ports()[0].buildings.clear()
	_display.show_view(view)
	assert_object(_crew()).is_null()


func _start(faction: int, balance: Balance) -> void:
	_balance = balance
	var map := SeaMap.open_sea()
	for index: int in 16:
		var way := Vector2.from_angle(index * TAU / 16.0)
		map.planted.append(PLACE + way * (9.0 + index % 4))
	var other: int = Faction.SPANISH if faction != Faction.SPANISH else Faction.FRENCH
	_simulation = Simulation.new(MatchConfig.create(
		[faction, other], [Vector2(0, -160), Vector2(600, -160)], _balance.target_score, map,
		[Vector2.ZERO, Vector2(600, 0)]
	), _balance)
	_state = _simulation._state
	(_state.ports.values()[0] as Port).add_building(Building.SAWMILL, PLACE)
	_simulation.advance(Simulation.STEP)
	_display = auto_free(WoodcutterDisplay.new())
	add_child(_display)
	_display.setup(
		map, func(_point: Vector2) -> float: return 0.0, _seen,
		func(tree: int) -> FallingTree: return _falling if tree == _falling_rank else null
	)
	_display.show_view(_simulation.view_for(1))


func after_test() -> void:
	_seen = Callable()
	_falling = null
	_falling_rank = Forest.NO_TREE


## Avance jusqu'à la chute du premier arbre, que la carte montre.
func _fell_first_tree() -> FallingTree:
	Vegetation.load_models()
	_falling_rank = _trees()[0]
	_falling = FallingTree.new()
	add_child(_falling)
	_falling.fall(
		Vegetation.model_of(&"jungle_tree"), Vegetation.material(),
		_state.map.forest().place_of(_falling_rank)
	)
	while not _state.felled.has(_falling_rank):
		_advance()
	return _falling


func _advance() -> void:
	_simulation.advance(STEP)
	_display.show_view(_simulation.view_for(1))
	_crew()._process(STEP)


func _trees() -> PackedInt32Array:
	return _state.farm_cart_at(PLACE).trees.duplicate()


func _crew() -> WoodcutterCrew:
	return _display.crew_at(PLACE)


func _shown() -> int:
	return _crew().figures().filter(func(figure: Node3D) -> bool: return figure.visible).size()


## Place de ceux que l'on voit. Les autres sont loin de tout.
func _places() -> Array[Vector3]:
	var places: Array[Vector3] = []
	for figure: MeshInstance3D in _crew().figures():
		places.append(figure.global_position if figure.visible else Vector3.INF)
	return places


func _check_no_jump(before: Array[Vector3]) -> void:
	var after: Array[Vector3] = _places()
	for index: int in before.size():
		if before[index] != Vector3.INF and after[index] != Vector3.INF:
			assert_float(before[index].distance_to(after[index])).is_less(0.6)
