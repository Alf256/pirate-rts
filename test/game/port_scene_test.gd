extends GdUnitTestSuite
## Vérifie le chargement du clic sur le port jusqu'à l'affichage.


func test_right_click_on_the_port_loads_a_cargo() -> void:
	var balance := Balance.new()
	var host := MatchHost.new(Simulation.new(MatchConfig.create(
		[Faction.FRENCH],
		[Vector2(14, 14)],
		balance.target_score,
		SeaMap.open_sea(),
		[Vector2.ZERO]
	), balance))
	var client := LocalMatchClient.new(host, 1)
	var scene: MatchScene = (load("res://game/match_scene.tscn") as PackedScene).instantiate()
	scene.setup(client, SeaMap.open_sea())
	var root: Node = auto_free(Node.new())
	for node: Node in [client, scene, host]:
		root.add_child(node)
	add_child(root)
	await await_millis(200)

	var ship: ShipNode = (scene.get_node("FleetDisplay") as FleetDisplay).node_for(1)
	var port: PortNode = (scene.get_node("PortDisplay") as PortDisplay).node_for(2)
	var label: Label3D = port.get_node("Label")
	assert_str(label.text).contains("1/%d" % balance.max_stockpile).contains("4:00")
	assert_bool((ship.get_node("Cargo") as Node3D).visible).is_false()
	_click(ship, MOUSE_BUTTON_LEFT)
	_click(port, MOUSE_BUTTON_RIGHT)
	# Le navire tourne puis approche : environ trois secondes.
	await await_millis(4500)
	assert_bool((ship.get_node("Cargo") as Node3D).visible).is_true()
	assert_str(label.text).contains("0/%d" % balance.max_stockpile)


func test_left_click_on_the_port_builds_then_cancels() -> void:
	var balance := Balance.new()
	var host := MatchHost.new(Simulation.new(MatchConfig.create(
		[Faction.PIRATE],
		[Vector2(20, 20)],
		balance.target_score,
		SeaMap.open_sea(),
		[Vector2.ZERO]
	), balance))
	var client := LocalMatchClient.new(host, 1)
	var scene: MatchScene = (load("res://game/match_scene.tscn") as PackedScene).instantiate()
	scene.setup(client, SeaMap.open_sea())
	var root: Node = auto_free(Node.new())
	for node: Node in [client, scene, host]:
		root.add_child(node)
	add_child(root)
	await await_millis(200)

	var panel: PortPanel = scene.get_node("Interface/PortPanel")
	var port: PortNode = (scene.get_node("PortDisplay") as PortDisplay).node_for(2)
	assert_bool(panel.visible).is_false()
	_click(port, MOUSE_BUTTON_LEFT)
	assert_bool(panel.visible).is_true()
	(panel.get_node("Content/Build") as Button).pressed.emit()
	await await_millis(200)
	var label: Label3D = port.get_node("BuildLabel")
	assert_bool(label.visible).is_true()
	assert_str(label.text).contains("1:30")
	(panel.get_node("Content/Cancel") as Button).pressed.emit()
	await await_millis(200)
	assert_bool(label.visible).is_false()


func _click(target: Node3D, button: MouseButton) -> void:
	var viewport: Viewport = target.get_viewport()
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = button
		click.pressed = pressed
		click.position = viewport.get_camera_3d().unproject_position(target.position)
		viewport.push_input(click, true)
