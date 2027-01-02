extends GdUnitTestSuite
## Les trappeurs vont chercher la bête de chaque cargaison : ils la tirent, la dépècent et
## rapportent la carcasse et la peau.

const CAMP: Vector2 = Vector2(40, 0)
const STEP: float = 0.1
## Plus long que toute chasse.
const HUNT: int = 900

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _display: DepositDisplay
var _herd: Herd


func test_the_taken_beast_is_shot_skinned_and_carried_home() -> void:
	for species: int in Herd.MODELS.size():
		_start(species)
		var where: String = "espèce %d" % species
		var count: int = _herd.multimesh.visible_instance_count
		_take_one()
		# Elle reste là, le temps qu'ils viennent.
		assert_int(_herd.multimesh.visible_instance_count).is_equal(count)
		assert_bool(_herd.has_prey()).is_true()
		var prey: Prey = null
		var steps: Array[int] = []
		var flayed: float = 0.0
		var before: Array[Vector3] = _places()
		for step: int in HUNT:
			_crew()._process(STEP)
			_check_no_jump(before, where)
			before = _places()
			var hunt: Hunt = _camp().hunt
			if hunt == null:
				break
			if hunt._step not in steps:
				steps.append(hunt._step)
			if hunt.prey != null and prey == null:
				prey = hunt.prey
				assert_int(_herd.multimesh.visible_instance_count).is_equal(count - 1)
				assert_bool(FarmDomain.encloses(_camp()._fence, prey.place())).is_false()
			if prey != null and is_instance_valid(prey):
				prey._process(STEP)
				var share: Variant = prey._body.get_instance_shader_parameter(&"flay")
				flayed = maxf(flayed, share if share != null else 0.0)
		assert_object(_camp().hunt).override_failure_message("%s : chasse sans fin" % where).is_null()
		assert_bool(prey.is_queued_for_deletion()).is_true()
		assert_array(steps).override_failure_message("%s : %s" % [where, steps]).contains(
			[Hunt.Step.APPROACH, Hunt.Step.AIM, Hunt.Step.CARRY, Hunt.Step.SET_DOWN]
		)
		assert_float(flayed).override_failure_message(where).is_equal(float(_herd.is_skinned()))


## Personne ne passe à travers la clôture : ils sortent et rentrent par l'ouverture.
func test_they_go_through_the_gate() -> void:
	_start(0)
	var camp: TrapperCamp = _camp()
	for turn: int in 16:
		var goal: Vector2 = CAMP + Vector2.from_angle(turn * TAU / 16.0) * 20.0
		for way: Array in [[camp.post(0), goal], [goal, camp.post(0)]]:
			var last: Vector2 = way[0]
			var crossings: int = 0
			for point: Vector2 in camp.way(way[0], way[1]):
				for index: int in camp._fence.size():
					var spot: Variant = Geometry2D.segment_intersects_segment(
						last, point, camp._fence[index], camp._fence[(index + 1) % camp._fence.size()]
					)
					if spot != null:
						crossings += 1
						assert_float(Geometry2D.get_closest_point_to_segment(
							spot as Vector2, camp._gate[0], camp._gate[1]
						).distance_to(spot as Vector2)).is_less(FarmFence.HALF_GATE)
				last = point
			assert_int(crossings).is_equal(1)
			assert_vector(last).is_equal_approx(way[1], Vector2.ONE * 0.5)


## La charrette attend devant l'ouverture : ils la contournent, et ne chassent pas contre elle.
func test_they_walk_around_the_waiting_cart() -> void:
	_start(0)
	var camp: TrapperCamp = _camp()
	# Une route qui tourne en arrivant : la charrette y attend de biais.
	var road: PackedVector2Array = [
		Vector2(24, -22), Vector2(33, -15), Vector2(37, -11), camp._gate[0], camp._gate[0] + Vector2(0, 1.5),
	]
	_port().roads.append(road)
	_display.show_view(_simulation.view_for(1))
	assert_int(camp._cart.size()).is_greater(3)
	for turn: int in 32:
		var goal: Vector2 = CAMP + Vector2.from_angle(turn * TAU / 32.0) * 20.0
		for way: Array in [[camp.post(0), goal], [goal, camp.post(0)]]:
			var walked: PackedVector2Array = [way[0]]
			walked.append_array(camp.way(way[0], way[1]))
			assert_array(Geometry2D.intersect_polyline_with_polygon(walked, camp._cart)).is_empty()
	for point: Vector2 in camp._tail:
		assert_bool(camp._can_be_shot(point)).is_false()
		# Le tireur est tout contre : le second ne se met pas dedans.
		for turn: int in 8:
			var aim: float = turn * TAU / 8.0
			var mate: Vector2 = camp.room_beside(point + Vector2.from_angle(aim) * 1.1, aim)
			assert_bool(FarmDomain.encloses(camp._cart, mate)).is_false()


func test_the_shot_scares_the_others_and_they_come_back() -> void:
	_start(0)
	_take_one()
	_herd.hold_prey(func(_place: Vector2) -> float: return 0.0)
	_herd._time = 100.0
	var before: Vector3 = _herd.shown_pose(0).origin
	auto_free(_herd.shoot_prey(MapSpace.to_map(_herd.transform * before) + Vector2(3, 0)))
	_herd._time = 100.0 + Herd.FLIGHT_TIME
	assert_float(_herd.shown_pose(0).origin.distance_to(_herd.pose(0, _herd._time).origin)).is_greater(3.0)
	_herd._time = 100.0 + Herd.CALM_AFTER + Herd.RETURN_TIME
	assert_vector(_herd.shown_pose(0).origin).is_equal_approx(_herd.pose(0, _herd._time).origin, Vector3.ONE * 0.01)


## La nuit, tout s'arrête et ils rentrent.
func test_night_calls_off_the_hunt() -> void:
	_start(0)
	_take_one()
	for step: int in 150:
		_crew()._process(STEP)
	assert_object(_camp().hunt).is_not_null()
	var node: DepositNode = _node()
	node.show_workers(Faction.FRENCH, true)
	for step: int in HUNT:
		_crew()._process(STEP)
	assert_object(_camp().hunt).is_null()
	assert_bool(_herd.has_prey()).is_false()
	assert_int(_figures().filter(func(figure: Node3D) -> bool: return figure.visible).size()).is_equal(0)
	node.show_workers(Faction.FRENCH, false)
	for step: int in HUNT:
		_crew()._process(STEP)
	assert_bool(_crew().is_away()).is_false()


## Sans camp, une bête prise disparaît aussitôt, comme avant.
func test_no_beast_waits_without_a_camp() -> void:
	_start(0)
	_port().opened.clear()
	_display.show_view(_simulation.view_for(1))
	var count: int = _herd.multimesh.visible_instance_count
	_herd.show_left(count - 1)
	assert_int(_herd.multimesh.visible_instance_count).is_equal(count - 1)


func _start(species: int) -> void:
	_balance = TestBalance.endless_day()
	var map := SeaMap.open_sea()
	map.islands.clear()
	map.islands.append(PackedVector2Array([
		Vector2(-90, -90), Vector2(90, -90), Vector2(90, 90), Vector2(-90, 90),
	]))
	map.deposits.append(Deposit.create(Goods.FURS, CAMP))
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.SPANISH], [Vector2(0, 200), Vector2(600, 200)],
		_balance.target_score, map, [Vector2.ZERO, Vector2(600, 0)]
	), _balance)
	_state = _simulation._state
	_port().opened.assign([Goods.FURS] as Array[int])
	_simulation.advance(Simulation.STEP)
	var ground: Callable = func(_point: Vector2) -> float: return 1.0
	if _display != null and is_instance_valid(_display):
		_display.free()
		_herd.free()
	_display = auto_free(DepositDisplay.new())
	add_child(_display)
	_display.show_deposits(map, ground)
	_herd = auto_free(Herd.new())
	_herd.position = MapSpace.to_scene(CAMP) + Vector3.UP
	add_child(_herd)
	_herd.settle(CAMP, ground, species)
	_herd.show_left(_balance.herd_size)
	_display.show_herds(func(_index: int) -> Herd: return _herd)
	_display.show_view(_simulation.view_for(1))
	for step: int in 20:
		_crew()._process(STEP)


func _take_one() -> void:
	_herd.show_left(_herd.multimesh.visible_instance_count - 1)


func _port() -> Port:
	return _state.ports.values()[0]


func _node() -> DepositNode:
	return _display.node_for(_state.map.deposits[0])


func _crew() -> LabourersNode:
	return _node().workers()


func _camp() -> TrapperCamp:
	return _node()._camp


func _figures() -> Array[Node]:
	return _crew().get_node("Figures").find_children("*", "MeshInstance3D", true, false)


func _places() -> Array[Vector3]:
	var places: Array[Vector3] = []
	for figure: MeshInstance3D in _figures():
		places.append(figure.global_position)
	return places


func _check_no_jump(before: Array[Vector3], where: String) -> void:
	var after: Array[Vector3] = _places()
	for index: int in before.size():
		assert_float(before[index].distance_to(after[index])).override_failure_message(where).is_less(0.4)
