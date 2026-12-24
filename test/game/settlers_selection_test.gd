extends GdUnitTestSuite
## Choisir des colons sur la carte et leur montrer une ressource, à la souris.

const PLAYER_ID: int = 1
const ENEMY_ID: int = 2
const PORT_PLACE: Vector2 = Vector2(0, 0)
const WOOD_PLACE: Vector2 = Vector2(34, -20)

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
	map.deposits.append(Deposit.create(Goods.WOOD, WOOD_PLACE))
	_state = Match.new(Balance.new(), 1000)
	_state.add_player(PLAYER_ID, Faction.FRENCH)
	_state.add_player(ENEMY_ID, Faction.SPANISH)
	_state.add_ship(PLAYER_ID, Vector2(-30, 30))
	var port: Port = _state.add_port(PLAYER_ID, PORT_PLACE)
	_state.add_settlers(port)
	_units = _state.settlers_of(port)
	for index: int in _units.size():
		_walk(_units[index], Vector2(20, 14 * index))
	_client = auto_free(RecordingClient.new())
	_scene = preload("res://game/match_scene.tscn").instantiate()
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
	assert_bool((_bar.get_node("%PortPanel") as Control).is_visible_in_tree()).is_true()
	assert_bool(_is_pressed(_units[1])).is_true()
	assert_bool(_is_pressed(_units[0])).is_false()
	assert_float(_ring().global_position.x).is_equal_approx(_units[1].position.x, 0.5)
	assert_float(_ring().global_position.z).is_equal_approx(_units[1].position.y, 0.5)
	(_bar.get_node("%PortActions") as PortActions).button_for(ClearingSystem.CLEAR).pressed.emit()
	assert_int(_client.orders[-1].target_id).is_equal(_units[1].id)


func test_a_right_click_on_a_deposit_sends_them_there() -> void:
	_click(WOOD_PLACE, MOUSE_BUTTON_RIGHT)
	assert_array(_client.orders).is_empty()
	_click(_units[1].position, MOUSE_BUTTON_LEFT)
	_click(WOOD_PLACE, MOUSE_BUTTON_RIGHT)
	assert_array(_client.orders).has_size(1)
	assert_int(_client.orders[0].target_id).is_equal(_units[1].id)
	assert_int(_client.orders[0].goods).is_equal(Goods.WOOD)
	_click(Vector2(-60, -10), MOUSE_BUTTON_RIGHT)
	assert_array(_client.orders).has_size(1)


func test_working_settlers_can_be_selected_and_a_free_unit_builds() -> void:
	_units[1].position = PORT_PLACE
	_units[1].trip_goods = Goods.NONE
	_units[1].clearing_time_left = 20.0
	_show()
	await await_millis(1500)
	var node: SettlersNode = (_scene.get_node("SettlersDisplay") as SettlersDisplay).node_for(_units[1].id)
	_push(_camera.unproject_position(node.global_position), MOUSE_BUTTON_LEFT)
	assert_bool(_is_pressed(_units[1])).is_true()
	(_bar.get_node("%PortActions") as PortActions).button_for(ClearingSystem.CLEAR).pressed.emit()
	assert_int(_client.orders[-1].target_id).is_equal(_units[0].id)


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
