extends GdUnitTestSuite
## Vérifie tout le chemin par l'interface : accueil, salon, puis clic sur la mer.


func test_player_hosts_alone_and_moves_a_ship() -> void:
	var runner: GdUnitSceneRunner = scene_runner("res://game/main.tscn")
	_press(runner, "HostButton")
	assert_bool((runner.find_child("StartButton", true, false) as Button).disabled).is_true()
	var factions: Node = runner.find_child("Factions", true, false)
	(factions.get_child(0) as Button).pressed.emit()
	_press(runner, "StartButton")
	await runner.simulate_frames(5)

	var ship: ShipNode = (runner.find_child("FleetDisplay", true, false) as FleetDisplay).node_for(1)
	assert_object(ship).is_not_null()
	var viewport: Viewport = ship.get_viewport()
	var target: Vector3 = ship.position + Vector3(20, 0, 15)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	click.position = viewport.get_camera_3d().unproject_position(target)
	viewport.push_input(click, true)

	# La durée attendue est en temps de jeu, donc dix fois plus courte en réel.
	runner.set_time_factor(10)
	await await_millis(6000)
	assert_float(ship.position.distance_to(target)).is_less(3.0)

	_press(runner, "LeaveButton")
	assert_object(runner.find_child("HostButton", true, false)).is_not_null()


func test_home_shows_the_version() -> void:
	var runner: GdUnitSceneRunner = scene_runner("res://game/main.tscn")
	var label: Label = runner.find_child("Version", true, false)
	assert_str(label.text).contains(GameVersion.current())


func test_invalid_address_shows_a_message() -> void:
	var runner: GdUnitSceneRunner = scene_runner("res://game/main.tscn")
	(runner.find_child("Address", true, false) as LineEdit).text = "bonjour"
	_press(runner, "JoinButton")
	assert_str((runner.find_child("Message", true, false) as Label).text).is_not_empty()


func _press(runner: GdUnitSceneRunner, button_name: String) -> void:
	(runner.find_child(button_name, true, false) as Button).pressed.emit()
