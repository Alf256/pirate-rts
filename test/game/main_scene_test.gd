extends GdUnitTestSuite
## Vérifie tout le chemin par l'interface : accueil, salon, puis clic sur la mer.

var _runner: GdUnitSceneRunner
var _camera: MatchCamera
var _ship: ShipNode


func before_test() -> void:
	_runner = scene_runner("res://game/main.tscn")


func _host_alone() -> void:
	_press("HostButton")
	assert_bool((_runner.find_child("StartButton", true, false) as Button).disabled).is_true()
	var factions: Node = _runner.find_child("Factions", true, false)
	(factions.get_child(0) as Button).pressed.emit()
	_press("StartButton")
	await _runner.simulate_frames(5)
	# La fenêtre du nom de la colonie prendrait le clavier (`colony_naming_test.gd`).
	(_runner.find_child("ColonyNaming", true, false) as ColonyNaming).is_proposed = true
	# Les feuilles des spécialités couvrent la carte.
	_press("Later")
	_camera = _runner.find_child("MatchCamera", true, false)
	_ship = (_runner.find_child("FleetDisplay", true, false) as FleetDisplay).node_for(1)


func test_right_click_moves_the_selected_ship_towards_the_pointer() -> void:
	await _host_alone()
	var target: Vector3 = _ship.position + Vector3(-15, 0, 20)
	_click(MOUSE_BUTTON_LEFT, _on_screen(_ship.position))
	_click(MOUSE_BUTTON_RIGHT, _on_screen(target))

	# La durée attendue est en temps de jeu, donc dix fois plus courte en réel.
	_runner.set_time_factor(10)
	await await_millis(6000)
	assert_float(_ship.position.distance_to(target)).is_less(3.0)

	_press("LeaveButton")
	assert_object(_runner.find_child("HostButton", true, false)).is_not_null()


func test_home_shows_the_version() -> void:
	var runner: GdUnitSceneRunner = scene_runner("res://game/main.tscn")
	var label: Label = runner.find_child("Version", true, false)
	assert_str(label.text).contains(GameVersion.current())


func test_the_title_scene_stops_when_the_lobby_opens() -> void:
	assert_object(_runner.find_child("TitleScene", true, false)).is_not_null()
	_press("HostButton")
	await _runner.simulate_frames(2)
	assert_object(_runner.find_child("TitleScene", true, false)).is_null()


func test_invalid_address_shows_a_message() -> void:
	(_runner.find_child("Address", true, false) as LineEdit).text = "bonjour"
	_press("JoinButton")
	assert_str((_runner.find_child("Message", true, false) as Label).text).is_not_empty()


func test_right_click_without_selection_gives_no_order() -> void:
	await _host_alone()
	var start: Vector3 = _ship.position
	_click(MOUSE_BUTTON_LEFT, _on_screen(start))
	_click(MOUSE_BUTTON_LEFT, _on_screen(start + Vector3(-30, 0, 30)))
	_click(MOUSE_BUTTON_RIGHT, _on_screen(start + Vector3(-15, 0, 20)))
	await await_millis(500)
	assert_vector(_ship.position).is_equal(start)


func test_a_key_pauses_the_match_while_the_camera_still_moves() -> void:
	await _host_alone()
	var session: NetSession = _runner.find_child("NetSession", true, false)
	var pause: PauseScreen = _runner.find_child("PauseScreen", true, false)
	assert_bool(pause.visible).is_false()
	_tap(PauseScreen.KEY)
	await get_tree().create_timer(0.1).timeout
	assert_bool(pause.visible).is_true()
	assert_bool(get_tree().paused).is_true()
	var time: float = session._host._simulation._state.time
	var size: float = _camera.size
	_click(MOUSE_BUTTON_WHEEL_UP, _on_screen(_ship.position))
	await get_tree().create_timer(0.3).timeout
	assert_float(_camera.size).is_less(size)
	assert_float(session._host._simulation._state.time).is_equal(time)
	_tap(PauseScreen.KEY)
	await get_tree().create_timer(0.3).timeout
	assert_bool(pause.visible).is_false()
	assert_float(session._host._simulation._state.time).is_greater(time)
	_tap(PauseScreen.KEY)
	await get_tree().create_timer(0.1).timeout
	_press("LeaveButton")
	assert_bool(get_tree().paused).is_false()


func test_victory_shows_the_ranking_until_the_player_leaves() -> void:
	await _host_alone()
	var session: NetSession = _runner.find_child("NetSession", true, false)
	session._host._simulation._state.add_score(1, Balance.new().target_score)
	await await_millis(300)
	assert_str((_runner.find_child("Title", true, false) as Label).text).is_equal("Victoire !")
	session.session_ended.emit("L'hôte a quitté la partie.")
	assert_object(_runner.find_child("Ranking", true, false)).is_not_null()
	_press("HomeButton")
	assert_object(_runner.find_child("HostButton", true, false)).is_not_null()


func test_the_wheel_zooms_smoothly_towards_the_pointer() -> void:
	await _host_alone()
	var pointer := Vector2(420, 260)
	var target: Vector2 = MapSpace.under_pointer(_camera, pointer)
	var before: float = _camera.size
	for _step: int in 5:
		_click(MOUSE_BUTTON_WHEEL_UP, pointer)
	await await_idle_frame()
	assert_float(_camera.size).is_less_equal(before)
	assert_float(_camera.size).is_greater(before / pow(MatchCamera.ZOOM_STEP, 5.0) * 1.01)
	await _zoom_ends()
	assert_float(_camera.size).is_equal_approx(before / pow(MatchCamera.ZOOM_STEP, 5.0), 0.05)
	assert_vector(MapSpace.under_pointer(_camera, pointer)).is_equal_approx(
		target, Vector2(0.05, 0.05)
	)


func test_camera_zooms_within_its_limits_and_stays_on_the_map() -> void:
	await _host_alone()
	for _step: int in 40:
		_click(MOUSE_BUTTON_WHEEL_DOWN, Vector2(300, 200))
	await _zoom_ends()
	assert_float(_camera.size).is_equal(MatchCamera.MAX_SIZE)
	for _step: int in 40:
		_click(MOUSE_BUTTON_WHEEL_UP, Vector2(300, 200))
	await _zoom_ends()
	assert_float(_camera.size).is_equal(MatchCamera.MIN_SIZE)
	var bounds: Rect2 = CaribbeanMap.create().bounds
	_camera.look_at_map(Vector2(9000, -9000))
	assert_vector(_camera.center()).is_equal(Vector2(bounds.end.x, bounds.position.y))


func test_keyboard_moves_the_camera(
	key: Key, direction: Vector2, _test_parameters := [
		[KEY_W, Vector2(-1, -1)], [KEY_UP, Vector2(-1, -1)],
		[KEY_S, Vector2(1, 1)], [KEY_DOWN, Vector2(1, 1)],
		[KEY_A, Vector2(-1, 1)], [KEY_LEFT, Vector2(-1, 1)],
		[KEY_D, Vector2(1, -1)], [KEY_RIGHT, Vector2(1, -1)],
	]
) -> void:
	await _host_alone()
	var before: Vector2 = _camera.center()
	_hold(key, true)
	await await_millis(200)
	_hold(key, false)
	var moved: Vector2 = _camera.center() - before
	assert_float(moved.normalized().dot(direction.normalized())).is_greater(0.99)


func test_dragging_the_middle_button_turns_the_view_and_a_key_brings_the_north_back() -> void:
	await _host_alone()
	var center: Vector2 = _camera.center()
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_MIDDLE
	motion.position = Vector2(650, 340)
	motion.relative = Vector2(200, 40)
	_camera.get_viewport().push_input(motion, true)
	assert_float(absf(_camera.yaw())).is_greater(0.3)
	assert_vector(_camera.center()).is_equal(center)
	_hold(MatchCamera.NORTH_KEY, true)
	_hold(MatchCamera.NORTH_KEY, false)
	await await_millis(1500)
	assert_float(_camera.yaw()).is_equal(0.0)


func _press(button_name: String) -> void:
	(_runner.find_child(button_name, true, false) as Button).pressed.emit()


func _hold(key: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)


func _tap(key: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = pressed
		_camera.get_viewport().push_input(event, true)


func _on_screen(point: Vector3) -> Vector2:
	return _camera.unproject_position(point)


func _click(button: MouseButton, screen_position: Vector2) -> void:
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = button
		click.pressed = pressed
		click.position = screen_position
		_camera.get_viewport().push_input(click, true)


func _zoom_ends() -> void:
	while _camera._wanted_size > 0.0:
		await await_idle_frame()
