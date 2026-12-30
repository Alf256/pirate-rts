extends GdUnitTestSuite
## De l'aurore au crépuscule, les ouvriers d'une exploitation travaillent, où que soit sa
## charrette ; le soir, chacun marche jusqu'à sa porte.

const SPOTS: Array[Vector2] = [
	Vector2(40, 0), Vector2(0, 45), Vector2(-45, 0), Vector2(0, -45), Vector2(45, 45),
]
const EVERY_FACTION: Array[int] = [Faction.FRENCH, Faction.ENGLISH, Faction.SPANISH, Faction.PIRATE]
const STEP: float = 0.1
## Plus long que tout trajet du soir.
const EVENING: int = 600

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _display: DepositDisplay


func test_every_crew_works_whatever_its_cart_does() -> void:
	for faction: int in EVERY_FACTION:
		_start(faction)
		var seen: Dictionary[int, bool] = {}
		for moment: int in 8:
			_simulation.advance(_balance.harvest_time / 7.0)
			for cart: FarmCart in _state.farm_carts.values():
				seen[cart.step] = true
			_check_all_work("camp %d, moment %d" % [faction, moment])
		assert_array(seen.keys()).contains([FarmCart.Step.LOAD, FarmCart.Step.OUT])
		_fill_the_stock()
		_simulation.advance(Simulation.STEP)
		assert_bool(_state.farm_carts.values().all(func(cart: FarmCart) -> bool:
			return cart.is_waiting())).is_true()
		_check_all_work("camp %d, stock plein" % faction)


func test_they_keep_working_after_a_click_an_upgrade_a_capture_and_a_return() -> void:
	_start(Faction.FRENCH)
	_fill_the_stock()
	_display.show_view(_view())
	_display.show_selected(_port().id)
	_check_all_work("clic")
	for goods: int in _port().opened:
		_port().opened_levels[goods] = 3
	_check_all_work("amélioration")
	_port().owner_id = 2
	_simulation.advance(Simulation.STEP)
	_check_all_work("port pris")
	_show_again()
	_check_all_work("retour dans la partie")


func test_they_work_again_after_a_night() -> void:
	_start(Faction.FRENCH, Balance.new())
	_fill_the_stock()
	_check_all_work("matin")
	_advance_until(false)
	_display.show_view(_view())
	for crew: LabourersNode in _crews():
		assert_bool(crew.is_away()).is_true()
		assert_bool(crew.is_processing()).is_true()
		for step: int in EVENING:
			crew._process(STEP)
		assert_int(_shown(crew)).is_equal(0)
	_advance_until(true)
	_display.show_view(_view())
	for crew: LabourersNode in _crews():
		for step: int in EVENING:
			crew._process(STEP)
	_check_all_work("lendemain")


## Ni saut, ni arrêt, ni disparition avant la porte.
func test_everyone_walks_all_the_way_to_the_door() -> void:
	for faction: int in EVERY_FACTION:
		for level: int in [1, 5]:
			_start(faction, Balance.new())
			for goods: int in _port().opened:
				_port().opened_levels[goods] = level
			_check_all_work("jour")
			_advance_until(false)
			_display.show_view(_view())
			for crew: LabourersNode in _crews():
				_check_the_walk(crew, "camp %d, niveau %d, geste %d" % [faction, level, crew.task()])


func _check_the_walk(crew: LabourersNode, title: String) -> void:
	for index: int in 4:
		var figure: MeshInstance3D = _figures(crew)[index]
		var trip: HomeTrip = crew._trips[index]
		assert_float(trip.length).override_failure_message("%s : pas de trajet" % title).is_greater(1.0)
	var before: Array[Vector3] = []
	for figure: MeshInstance3D in _figures(crew):
		before.append(figure.global_position)
	for step: int in EVENING:
		crew._process(STEP)
		for index: int in 4:
			var figure: MeshInstance3D = _figures(crew)[index]
			var trip: HomeTrip = crew._trips[index]
			var gap: float = figure.global_position.distance_to(before[index])
			before[index] = figure.global_position
			var where: String = "%s, ouvrier %d, pas %d" % [title, index, step]
			if trip.is_inside() and not figure.visible:
				assert_float(before[index].distance_to(trip.points[-1])).override_failure_message(where).is_less(0.1)
				continue
			assert_bool(figure.visible).override_failure_message(where).is_true()
			# Le rang se défait en marchant : il fait alors un peu plus que son pas.
			assert_float(gap).override_failure_message("%s : saut de %.2f" % [where, gap]).is_less(0.6)
			# Il se met en marche peu à peu.
			if trip.travelled() > 1.0:
				assert_float(figure.get_instance_shader_parameter(&"walk")).override_failure_message(where).is_greater(0.8)
	assert_int(_shown(crew)).override_failure_message(title).is_equal(0)


## Leur geste avance : l'image change d'un instant à l'autre.
func _check_all_work(title: String) -> void:
	_display.show_view(_view())
	assert_array(_crews()).has_size(_port().opened.size())
	for crew: LabourersNode in _crews():
		var where: String = "%s, geste %d" % [title, crew.task()]
		assert_bool(crew.is_processing()).override_failure_message("%s : figés" % where).is_true()
		for step: int in 20:
			crew._process(STEP)
		_display.show_view(_view())
		if crew.task() in [LabourersNode.TASKS[Goods.FOOD], LabourersNode.TASKS[Goods.FURS]]:
			_check_the_field(crew, where)
			continue
		var figure: MeshInstance3D = _figures(crew)[0]
		var phase: float = figure.get_instance_shader_parameter(&"phase")
		crew._process(STEP)
		assert_float(figure.get_instance_shader_parameter(&"work")).override_failure_message(where).is_greater(0.9)
		assert_float(figure.get_instance_shader_parameter(&"phase")).override_failure_message(where).is_greater(phase)


## Au champ, chacun a sa tâche : aucun ne reste figé plus d'un instant.
func _check_the_field(crew: LabourersNode, where: String) -> void:
	var still: PackedInt32Array = [0, 0, 0, 0]
	for step: int in 100:
		var before: Array[Vector4] = []
		for figure: MeshInstance3D in _figures(crew):
			before.append(_pose_of(figure))
		crew._process(STEP)
		for index: int in 4:
			var figure: MeshInstance3D = _figures(crew)[index]
			still[index] = still[index] + 1 if _pose_of(figure).is_equal_approx(before[index]) else 0
			assert_int(still[index]).override_failure_message("%s : %d figé" % [where, index]).is_less(20)


func _pose_of(figure: MeshInstance3D) -> Vector4:
	var place: Vector3 = figure.global_position
	var arms: Variant = figure.get_instance_shader_parameter(&"act_arms")
	var pose: Variant = figure.get_instance_shader_parameter(&"act_pose")
	var sum: float = 0.0
	for shape: Variant in [arms, pose]:
		if shape is Vector4:
			sum += (shape as Vector4).dot(Vector4(1.0, 1.7, 2.3, 3.1))
	return Vector4(place.x, place.y, place.z, sum)


func _start(faction: int, balance: Balance = TestBalance.endless_day()) -> void:
	_balance = balance
	var kinds: Array[int] = []
	for goods: int in DepositLayouts.MODELS:
		if faction != Faction.PIRATE or goods in [Goods.FOOD, Goods.STONE]:
			kinds.append(goods)
	var map := SeaMap.open_sea()
	map.islands.clear()
	map.islands.append(PackedVector2Array([
		Vector2(-90, -90), Vector2(90, -90), Vector2(90, 90), Vector2(-90, 90),
	]))
	for index: int in kinds.size():
		map.deposits.append(Deposit.create(kinds[index], SPOTS[index]))
	var other: int = Faction.SPANISH if faction == Faction.FRENCH else Faction.FRENCH
	_simulation = Simulation.new(MatchConfig.create(
		[faction, other], [Vector2(0, 200), Vector2(600, 200)], _balance.target_score, map,
		[Vector2.ZERO, Vector2(600, 0)]
	), _balance)
	_state = _simulation._state
	_port().opened.assign(kinds)
	_simulation.advance(Simulation.STEP)
	_show_again()


func _show_again() -> void:
	if _display != null and is_instance_valid(_display):
		_display.free()
	_display = auto_free(DepositDisplay.new())
	add_child(_display)
	_display.show_deposits(_state.map, func(_point: Vector2) -> float: return 0.0)


func _fill_the_stock() -> void:
	for goods: int in _port().opened:
		_port().stockpile[goods] = _port().stockpile_limit(_balance)
		var cart: FarmCart = _state.farm_cart_for(_port(), goods)
		cart.is_loading = false
		cart.carried = goods
		cart.step = FarmCart.Step.OUT
		cart.walked = 0.0


func _advance_until(is_work_time: bool) -> void:
	while DayCycle.is_work_time(_balance, _state.time) != is_work_time:
		_simulation.advance(1.0)


func _view() -> PlayerView:
	return _simulation.view_for(1)


func _port() -> Port:
	return _state.ports.values()[0]


func _crews() -> Array[LabourersNode]:
	var crews: Array[LabourersNode] = []
	for deposit: Deposit in _state.map.deposits:
		if _display.node_for(deposit).workers() != null:
			crews.append(_display.node_for(deposit).workers())
	return crews


func _figures(crew: LabourersNode) -> Array[Node]:
	return crew.get_node("Figures").find_children("*", "MeshInstance3D", true, false)


func _shown(crew: LabourersNode) -> int:
	return _figures(crew).filter(func(figure: Node3D) -> bool: return figure.visible).size()
