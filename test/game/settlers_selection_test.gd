extends GdUnitTestSuite
## Choisir des colons sur la carte et leur montrer une ressource, à la souris.

const PLAYER_ID: int = 1
const ENEMY_ID: int = 2
const PORT_PLACE: Vector2 = Vector2(0, 0)
const FOOD_PLACE: Vector2 = Vector2(34, -20)
const TREE_PLACE: Vector2 = Vector2(-10, -38)

var _state: Match
var _client: RecordingClient
var _scene: MatchScene
var _camera: MatchCamera
var _bar: ControlBar
var _units: Array[Settlers] = []


class RecordingClient:
	extends MatchClient
	var orders: Array[Order] = []

	func send_order(order: Order) -> void:
		orders.append(order)


func before_test() -> void:
	var map := SeaMap.open_sea()
	map.deposits.append(Deposit.create(Goods.FOOD, FOOD_PLACE))
	map.planted = [TREE_PLACE]
	_state = Match.new(Balance.new(), 1000, map)
	_state.add_player(PLAYER_ID, Faction.FRENCH)
	_state.add_player(ENEMY_ID, Faction.SPANISH)
	_state.add_ship(PLAYER_ID, Vector2(-30, 30))
	var port: Port = _state.add_port(PLAYER_ID, PORT_PLACE)
	_state.add_settlers(port)
	_units = _state.settlers_of(port)
	for index: int in _units.size():
		_walk(_units[index], Vector2(20, 14 * index))
	_client = auto_free(RecordingClient.new())
	_scene = TestMatchScene.create()
	_scene.setup(_client, map)
	add_child(auto_free(_scene))
	_show()
	await await_idle_frame()
	_camera = _scene.get_node("MatchCamera")
	_camera.look_at_map(PORT_PLACE)
	_bar = _scene.get_node("Interface/ControlBar")


func test_a_click_on_settlers_shows_their_port_and_circles_them() -> void:
	_click(_units[1].position, MOUSE_BUTTON_LEFT)
	await await_millis(60)
	assert_bool((_bar.get_node("%SettlersPanel") as Control).is_visible_in_tree()).is_true()
	assert_bool(_is_pressed(_units[1])).is_true()
	assert_bool(_is_pressed(_units[0])).is_false()
	assert_float(_ring().global_position.x).is_equal_approx(_units[1].position.x, 0.5)
	assert_float(_ring().global_position.z).is_equal_approx(_units[1].position.y, 0.5)
	assert_int(_builder_of_a_distillery()).is_equal(_units[1].id)


## Les exploitations se bâtissent depuis le menu du port.
func test_a_right_click_on_a_wild_deposit_only_says_what_to_build() -> void:
	var said: Array[String] = []
	(_scene.get_node("SettlersSelection") as SettlersSelection).sent.connect(said.append)
	_click(_units[1].position, MOUSE_BUTTON_LEFT)
	_click(FOOD_PLACE, MOUSE_BUTTON_RIGHT)
	assert_array(_client.orders).is_empty()
	assert_array(said).contains_exactly([OpeningSystem.explain(Goods.FOOD)])


## Bâtie, elle a ses ouvriers et sa charrette : personne n'y va.
func test_a_right_click_on_an_exploitation_only_says_that_it_works_alone() -> void:
	(_state.ports.values()[0] as Port).opened.append(Goods.FOOD)
	_show()
	var said: Array[String] = []
	(_scene.get_node("SettlersSelection") as SettlersSelection).sent.connect(said.append)
	_click(FOOD_PLACE, MOUSE_BUTTON_RIGHT)
	assert_array(said).is_empty()
	_click(_units[1].position, MOUSE_BUTTON_LEFT)
	_click(FOOD_PLACE, MOUSE_BUTTON_RIGHT)
	_click(Vector2(-60, -10), MOUSE_BUTTON_RIGHT)
	assert_array(_client.orders).is_empty()
	assert_array(said).contains_exactly([SettlersSelection.ALONE])


func test_a_right_click_on_a_tree_sends_them_to_cut_it() -> void:
	_click(_units[1].position, MOUSE_BUTTON_LEFT)
	_click(TREE_PLACE + Vector2(-1.0, 0.0), MOUSE_BUTTON_RIGHT)
	assert_array(_client.orders).has_size(1)
	assert_str(_client.orders[0].type).is_equal(WoodcuttingSystem.CUT)
	assert_int(_client.orders[0].target_id).is_equal(_units[1].id)
	assert_vector(_client.orders[0].target).is_equal(TREE_PLACE)
	# Une fois abattu, il ne se vise plus.
	_client.event_received.emit(MatchEvent.create(
		WoodcuttingSystem.FELLED, {WoodcuttingSystem.TREES: PackedInt32Array([0])}
	))
	_click(TREE_PLACE, MOUSE_BUTTON_RIGHT)
	assert_array(_client.orders).has_size(1)


func test_working_settlers_can_be_selected_and_a_free_unit_builds() -> void:
	_units[1].position = Vector2(18, 10)
	_units[1].trip_goods = Goods.NONE
	_units[1].building = Building.TOWER
	_units[1].building_place = Vector2(20, 10)
	_units[1].building_time_left = 20.0
	_units[1].is_working = true
	_units[1].work_place = Vector2(20, 10)
	_show()
	await await_millis(1500)
	var node: SettlersNode = (_scene.get_node("SettlersDisplay") as SettlersDisplay).node_for(_units[1].id)
	_push(_camera.unproject_position(node.global_position), MOUSE_BUTTON_LEFT)
	assert_bool(_is_pressed(_units[1])).is_true()
	assert_int(_builder_of_a_distillery()).is_equal(_units[0].id)


func test_a_ship_or_an_empty_click_drops_the_settlers() -> void:
	for place: Vector2 in [Vector2(-30, 30), Vector2(-60, -10)]:
		_click(_units[0].position, MOUSE_BUTTON_LEFT)
		await await_millis(60)
		assert_bool(_ring().is_visible_in_tree()).is_true()
		_click(place, MOUSE_BUTTON_LEFT)
		await await_millis(60)
		assert_bool(_ring().is_visible_in_tree()).is_false()


func test_enemy_settlers_cannot_be_selected() -> void:
	var enemy_port: Port = _state.add_port(ENEMY_ID, Vector2(-25, -45))
	_state.add_settlers(enemy_port)
	var enemy: Settlers = _state.settlers_of(enemy_port)[0]
	_walk(enemy, Vector2(-20, -30))
	_show()
	await await_idle_frame()
	_click(enemy.position, MOUSE_BUTTON_LEFT)
	assert_bool((_bar.get_node("%Panel") as Control).visible).is_false()


## Unité à qui la barre confierait une distillerie.
func _builder_of_a_distillery() -> int:
	var builders: Array[int] = []
	var note: Callable = func(_building: int, settlers_id: int) -> void: builders.append(settlers_id)
	_bar.place_wanted.connect(note)
	(_bar.get_node("%PortMenu/%PortActions") as PortActions).button_for(
		BuildingSystem.ORDERS[Building.DISTILLERY]
	).pressed.emit()
	_bar.place_wanted.disconnect(note)
	return builders[0]


func _walk(unit: Settlers, place: Vector2) -> void:
	unit.position = place
	unit.trip_goods = Goods.WOOD
	unit.goods = Goods.WOOD
	unit.time_left = 60.0


func _is_pressed(unit: Settlers) -> bool:
	var row: SettlersRow = (_bar.get_node("%SettlersPanel") as SettlersPanel).row_for(unit.id)
	return (row.get_node("Name") as Button).button_pressed


func _ring() -> Node3D:
	return _scene.get_node("SettlersSelection").get_child(0)


func _show() -> void:
	_client.view_received.emit(PlayerView.capture(_state, PLAYER_ID))


func _click(point: Vector2, button: MouseButton) -> void:
	_push(_camera.unproject_position(MapSpace.to_scene(point)), button)


func _push(at: Vector2, button: MouseButton) -> void:
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = button
		click.pressed = pressed
		click.position = at
		get_viewport().push_input(click, true)
