extends GdUnitTestSuite
## Choisir plusieurs unités ensemble et leur donner un ordre commun, à la souris.

const PLAYER_ID: int = 1
const ENEMY_ID: int = 2
const SHIP_PLACE: Vector2 = Vector2(-45, 0)
const LAND_PLACE: Vector2 = Vector2(10, -15)
const SEA_PLACE: Vector2 = Vector2(-50, 25)
const FOOD_PLACE: Vector2 = Vector2(30, 24)
const FAR_FOOD_PLACE: Vector2 = Vector2(30, -190)
const TREE_PLACE: Vector2 = Vector2(4, 22)

var _state: Match
var _client: RecordingClient
var _scene: MatchScene
var _camera: MatchCamera
var _ship: Ship
var _units: Array[Soldiers] = []
var _settlers: Array[Settlers] = []
var _enemy: Soldiers


class RecordingClient:
	extends MatchClient
	var orders: Array[Order] = []
	## Applique aussi les ordres acceptés, comme l'hôte.
	var state: Match
	var systems: Array[GameSystem] = [
		HarvestSystem.new(), SoldiersSystem.new(), OpeningSystem.new(),
	]
	var refusals: Array[String] = []

	func send_order(order: Order) -> void:
		orders.append(order)
		if state == null:
			return
		for system: GameSystem in systems:
			if order.type in system.order_types():
				var refusal: String = system.rejection_for(state, PLAYER_ID, order)
				if refusal.is_empty():
					system.apply_order(state, PLAYER_ID, order)
				else:
					refusals.append(refusal)


func before_test() -> void:
	var map := SeaMap.open_sea()
	map.bounds = Rect2(-600, -600, 1200, 1200)
	map.islands = [PackedVector2Array([
		Vector2(-25, -80), Vector2(120, -80), Vector2(120, 80), Vector2(-25, 80)
	])]
	map.deposits.append(Deposit.create(Goods.FOOD, FOOD_PLACE))
	# Pour un second port, qui a la même ressource de son côté.
	map.deposits.append(Deposit.create(Goods.FOOD, FAR_FOOD_PLACE))
	map.planted = [TREE_PLACE]
	_state = Match.new(Balance.new(), 1000, map)
	_state.add_player(PLAYER_ID, Faction.FRENCH)
	_state.add_player(ENEMY_ID, Faction.SPANISH)
	_ship = _state.add_ship(PLAYER_ID, SHIP_PLACE)
	var port: Port = _state.add_port(PLAYER_ID, Vector2(-25, 60))
	_state.add_settlers(port)
	port.opened.append(Goods.FOOD)
	_settlers = _state.settlers_of(port)
	for index: int in _settlers.size():
		_settlers[index].position = Vector2(38, 4 + 9 * index)
		_settlers[index].trip_goods = Goods.WOOD
		_settlers[index].goods = Goods.WOOD
		_settlers[index].time_left = 60.0
	_units = [
		_state.add_soldiers(PLAYER_ID, Vector2(0, 5)), _state.add_soldiers(PLAYER_ID, Vector2(18, 5)),
	]
	_enemy = _state.add_soldiers(ENEMY_ID, Vector2(9, -5))
	_client = auto_free(RecordingClient.new())
	_scene = preload("res://game/match_scene.tscn").instantiate()
	_scene.setup(_client, map)
	add_child(auto_free(_scene))
	_show()
	await await_idle_frame()
	_camera = _scene.get_node("MatchCamera")
	_camera.look_at_map(Vector2.ZERO)


func test_a_rectangle_takes_ships_and_soldiers_but_leaves_settlers_and_enemies() -> void:
	_frame_all()
	assert_array(_ships()).contains_exactly([_ship.id])
	assert_array(_soldiers()).contains_exactly_in_any_order(_unit_ids())
	assert_array(_chosen_settlers()).is_empty()
	assert_bool(_is_shown("%ShipPanel")).is_true()
	assert_str(_text("%SoldiersPanel/%SoldiersName")).contains("2 unités")
	assert_str(_text("%SoldiersPanel/%SoldiersState")).contains("12/12")
	assert_bool(_is_shown("%SoldiersPanel/%SoldiersHelp")).is_false()
	await await_millis(60)
	assert_int(_visible_rings("SoldiersSelection")).is_equal(2)


func test_shift_adds_units_and_a_plain_click_keeps_only_one() -> void:
	_click(SHIP_PLACE)
	_click(_units[0].position, true)
	_click(_units[1].position, true)
	assert_array(_ships()).contains_exactly([_ship.id])
	assert_array(_soldiers()).contains_exactly(_unit_ids())
	# Ni la mer ni des colons ne défont un groupe quand Maj est tenue.
	_click(SEA_PLACE, true)
	_click(_settlers[0].position, true)
	assert_array(_ships()).has_size(1)
	assert_array(_soldiers()).has_size(2)
	assert_array(_chosen_settlers()).is_empty()
	_click(_units[1].position)
	assert_array(_ships()).is_empty()
	assert_array(_soldiers()).contains_exactly([_units[1].id])
	assert_bool(_is_shown("%SoldiersPanel/%SoldiersHelp")).is_true()
	_click(SHIP_PLACE, true)
	assert_array(_soldiers()).has_size(1)
	_click(SHIP_PLACE)
	assert_array(_ships()).has_size(1)
	assert_array(_soldiers()).is_empty()


func test_a_click_on_land_sends_soldiers_side_by_side_and_leaves_the_ship() -> void:
	_frame_all()
	_order(LAND_PLACE)
	assert_array(_types()).contains_exactly([SoldiersSystem.MOVE, SoldiersSystem.MOVE])
	var places: Array = _client.orders.map(func(order: Order) -> Vector2: return order.target)
	assert_float((places[0] as Vector2).distance_to(places[1] as Vector2)).is_equal_approx(
		SoldiersSelection.SPACING, 0.1
	)
	# Celle de gauche reste à gauche.
	var left: Order = _client.orders.filter(
		func(order: Order) -> bool: return order.target_id == _units[0].id
	)[0]
	for place: Vector2 in places:
		assert_float(place.distance_to(LAND_PLACE)).is_less(10.0)
		assert_float(left.target.x).is_less_equal(place.x)


func test_a_click_at_sea_moves_only_the_ship() -> void:
	_frame_all()
	_order(SEA_PLACE)
	assert_array(_types()).contains_exactly([MovementSystem.MOVE])
	assert_array(_client.orders[0].ship_ids).contains_exactly([_ship.id])


func test_a_click_on_a_chosen_ship_embarks_the_nearest_unit_first() -> void:
	_frame_all()
	_order(SHIP_PLACE)
	assert_array(_types()).contains_exactly([SoldiersSystem.EMBARK, SoldiersSystem.EMBARK])
	assert_int(_client.orders[0].target_id).is_equal(_units[0].id)


func test_a_lost_ship_leaves_the_soldiers_chosen() -> void:
	_frame_all()
	_state.ships.erase(_ship.id)
	_show()
	assert_array(_ships()).is_empty()
	assert_array(_soldiers()).has_size(2)
	_units[0].ship_id = 99
	_show()
	assert_array(_soldiers()).contains_exactly([_units[1].id])


func test_a_rectangle_takes_settlers_when_there_is_nothing_else() -> void:
	_frame([_settlers[0].position, _settlers[1].position])
	assert_array(_chosen_settlers()).contains_exactly_in_any_order(_settlers_ids())
	assert_bool(_is_shown("%SettlersPanel")).is_true()
	assert_str(_text("%SettlersHelp")).contains("2 unités choisies")
	await await_millis(60)
	assert_int(_visible_rings("SettlersSelection")).is_equal(2)
	_show()
	assert_array(_chosen_settlers()).has_size(2)
	_order(FOOD_PLACE)
	assert_array(_types()).contains_exactly([HarvestSystem.ASSIGN, HarvestSystem.ASSIGN])
	assert_array(_targets()).contains_exactly_in_any_order(_settlers_ids())
	_client.orders.clear()
	_order(TREE_PLACE)
	assert_array(_types()).contains_exactly([WoodcuttingSystem.CUT, WoodcuttingSystem.CUT])
	assert_array(_targets()).contains_exactly_in_any_order(_settlers_ids())


func test_a_group_stays_chosen_when_one_unit_opens_a_wild_deposit() -> void:
	_client.state = _state
	var port: Port = _state.ports_of(PLAYER_ID)[0]
	port.opened.clear()
	port.stockpile = {Goods.WOOD: 3}
	_show()
	_frame([_settlers[0].position, _settlers[1].position])
	_client.send_order(OpeningSystem.open_order(_settlers[0].id, Goods.FOOD))
	assert_array(_client.refusals).is_empty()
	assert_int(port.stock_of(Goods.WOOD)).is_equal(1)
	assert_int(_settlers.filter(func(unit: Settlers) -> bool: return unit.is_opening).size()).is_equal(1)
	_show()
	assert_array(_chosen_settlers()).contains_exactly_in_any_order(_settlers_ids())
	_client.orders.clear()
	_order(FOOD_PLACE)
	assert_array(_client.orders).has_size(2)


func test_settlers_of_a_port_too_far_keep_their_work() -> void:
	var far_port: Port = _state.add_port(PLAYER_ID, Vector2(20, -190))
	assert_array(far_port.harvestable).contains([Goods.FOOD])
	far_port.opened.append(Goods.FOOD)
	var far: Settlers = _state.settlers_of(far_port)[0]
	far.position = Vector2(26, 8)
	far.trip_goods = Goods.WOOD
	far.time_left = 60.0
	_show()
	await await_idle_frame()
	_click(_settlers[0].position)
	_click(far.position, true)
	assert_array(_chosen_settlers()).contains_exactly([_settlers[0].id, far.id])
	_order(FOOD_PLACE)
	assert_array(_targets()).contains_exactly([_settlers[0].id])


func test_the_nearest_unit_embarks_and_the_other_stays_chosen() -> void:
	_client.state = _state
	_ship.position = Vector2(-38, 0)
	_show()
	await await_millis(400)
	_frame_all()
	_order(_ship.position)
	assert_int(_units[0].boarding_ship_id).is_equal(_ship.id)
	assert_int(_units[1].boarding_ship_id).is_equal(0)
	assert_array(_client.refusals).has_size(1)
	for _step: int in 400:
		_client.systems[1].tick(_state, 0.05)
	_show()
	assert_int(_units[0].ship_id).is_equal(_ship.id)
	assert_array(_soldiers()).contains_exactly([_units[1].id])
	assert_array(_ships()).has_size(1)


func test_shift_adds_settlers_and_soldiers_replace_them() -> void:
	_click(_settlers[0].position)
	assert_array(_chosen_settlers()).contains_exactly([_settlers[0].id])
	_click(_settlers[1].position, true)
	assert_array(_chosen_settlers()).contains_exactly(_settlers_ids())
	_click(_settlers[1].position)
	assert_array(_chosen_settlers()).contains_exactly([_settlers[1].id])
	assert_str(_text("%SettlersHelp")).not_contains("unités choisies")
	_click(_units[0].position, true)
	assert_array(_chosen_settlers()).is_empty()
	assert_array(_soldiers()).has_size(1)


func _ships() -> Array[int]:
	return (_scene.get_node("Interface/Selection") as Selection).selected_ids()


func _soldiers() -> Array[int]:
	return (_scene.get_node("SoldiersSelection") as SoldiersSelection).chosen_ids()


func _chosen_settlers() -> Array[int]:
	return (_scene.get_node("SettlersSelection") as SettlersSelection).chosen_ids()


func _unit_ids() -> Array:
	return _units.map(func(unit: Soldiers) -> int: return unit.id)


func _settlers_ids() -> Array:
	return _settlers.map(func(unit: Settlers) -> int: return unit.id)


func _types() -> Array:
	return _client.orders.map(func(order: Order) -> StringName: return order.type)


func _targets() -> Array:
	return _client.orders.map(func(order: Order) -> int: return order.target_id)


func _bar_node(path: String) -> Control:
	return _scene.get_node("Interface/ControlBar").get_node(path)


func _is_shown(path: String) -> bool:
	return _bar_node(path).is_visible_in_tree()


func _text(path: String) -> String:
	return (_bar_node(path) as Label).text


## Les cercles des arbres et des destinations sont des `RangeRing`.
func _visible_rings(selection: String) -> int:
	return _scene.get_node(selection).get_children().filter(
		func(node: Node3D) -> bool: return node.visible and not node is RangeRing
	).size()


func _show() -> void:
	_client.view_received.emit(PlayerView.capture(_state, PLAYER_ID))


func _click(point: Vector2, shift: bool = false) -> void:
	_drag(point, point, shift)


func _order(point: Vector2) -> void:
	_push(point, MOUSE_BUTTON_RIGHT, true)
	_push(point, MOUSE_BUTTON_RIGHT, false)


func _drag(from: Vector2, to: Vector2, shift: bool = false) -> void:
	_push(from, MOUSE_BUTTON_LEFT, true, shift)
	_push(to, MOUSE_BUTTON_LEFT, false, shift)


func _frame_all() -> void:
	_frame([
		SHIP_PLACE, _units[0].position, _units[1].position, _enemy.position,
		_settlers[0].position, _settlers[1].position,
	])


## Rectangle à l'écran autour de ces points de la carte.
func _frame(points: Array[Vector2]) -> void:
	var rectangle := Rect2(_on_screen(points[0]), Vector2.ZERO)
	for point: Vector2 in points:
		rectangle = rectangle.expand(_on_screen(point))
	rectangle = rectangle.grow(12.0)
	_push_at(rectangle.position, MOUSE_BUTTON_LEFT, true)
	_push_at(rectangle.end, MOUSE_BUTTON_LEFT, false)


func _push(point: Vector2, button: MouseButton, pressed: bool, shift: bool = false) -> void:
	_push_at(_on_screen(point), button, pressed, shift)


## Vise le sol là où il est : le relief déplace un point à l'écran.
func _on_screen(point: Vector2) -> Vector2:
	var height: float = maxf(_state.map.height_at(point), 0.0)
	return _camera.unproject_position(MapSpace.to_scene(point) + Vector3.UP * height)


func _push_at(at: Vector2, button: MouseButton, pressed: bool, shift: bool = false) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = button
	click.pressed = pressed
	click.shift_pressed = shift
	click.position = at
	get_viewport().push_input(click, true)
