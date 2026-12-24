extends GdUnitTestSuite
## Vérifie tout le chemin : clic, client, hôte, simulation, vue, affichage.


func test_right_click_moves_the_ship_towards_the_pointer() -> void:
	var runner: GdUnitSceneRunner = scene_runner("res://game/main.tscn")
	await runner.simulate_frames(5)
	var fleet: FleetDisplay = runner.find_child("FleetDisplay", true, false)
	var ship: ShipNode = fleet.node_for(1)
	assert_object(ship).is_not_null()
	var viewport: Viewport = ship.get_viewport()
	var camera: Camera3D = viewport.get_camera_3d()
	var target := Vector2(20, 15)
	assert_vector(ship.position).is_equal(Vector3.ZERO)

	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	click.position = camera.unproject_position(MapSpace.to_scene(target))
	viewport.push_input(click, true)

	# La durée attendue est en temps de jeu, donc dix fois plus courte en réel.
	runner.set_time_factor(10)
	await await_millis(6000)
	assert_float(ship.position.distance_to(MapSpace.to_scene(target))).is_less(3.0)
