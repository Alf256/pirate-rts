extends GdUnitTestSuite
## Choix du point de retour, du bouton jusqu'à l'ordre reçu par l'hôte.


func test_player_picks_the_return_point_on_the_map() -> void:
	var map: SeaMap = CaribbeanMap.create()
	var simulation := Simulation.new(
		MatchConfig.create([Faction.FRENCH], [Vector2(map.europe_edge_x(), 0)], 1000, map)
	)
	simulation._state.ships[1].cargo = Goods.FURS
	simulation.advance(1.0)
	var host := MatchHost.new(simulation)
	var client := LocalMatchClient.new(host, 1)
	var scene: MatchScene = (load("res://game/match_scene.tscn") as PackedScene).instantiate()
	scene.setup(client, map)
	var root: Node = auto_free(Node.new())
	for node: Node in [client, scene, host]:
		root.add_child(node)
	add_child(root)
	await await_millis(200)

	var panel: VoyagePanel = scene.get_node("Interface/VoyagePanel")
	var hint: Label = panel.get_node("Hint")
	assert_int(panel.get_child_count()).is_equal(2)
	var button: Button = panel.get_child(1)
	assert_str(button.text).contains("0:5")
	button.pressed.emit()
	assert_bool(hint.visible).is_true()

	var camera: MatchCamera = scene.get_node("MatchCamera")
	assert_float(camera.center().x).is_greater(map.europe_edge_x() - 50.0)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = camera.unproject_position(MapSpace.to_scene(Vector2(590, 25)))
	camera.get_viewport().push_input(click, true)
	await await_millis(200)
	assert_float(simulation.view_for(1).voyages[1].return_point.y).is_equal_approx(25.0, 0.5)
	assert_bool(hint.visible).is_false()
	assert_int(scene.get_node("VoyageMarkers").get_child_count()).is_equal(1)
