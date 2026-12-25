extends GdUnitTestSuite
## Les colons à l'écran et leur panneau, du bouton jusqu'à l'hôte.


func test_the_panel_sends_settlers_to_another_deposit_and_they_are_shown_walking() -> void:
	var map := SeaMap.open_sea()
	map.deposits.append(Deposit.create(Goods.GOLD, Vector2(0, 40)))
	TestMaps.plant(map, Vector2(40, 0))
	var simulation := Simulation.new(
		MatchConfig.create([Faction.FRENCH], [Vector2(-60, 0)], 1000, map, [Vector2.ZERO])
	)
	TestMaps.open_everything(simulation)
	var host := MatchHost.new(simulation)
	var client := LocalMatchClient.new(host, 1)
	var scene: MatchScene = (load("res://game/match_scene.tscn") as PackedScene).instantiate()
	scene.setup(client, map)
	var root: Node = auto_free(Node.new())
	for node: Node in [client, scene, host]:
		root.add_child(node)
	add_child(root)
	await await_millis(1200)

	var unit: Settlers = simulation.view_for(1).settlers.values()[0]
	var shown: SettlersNode = (scene.get_node("SettlersDisplay") as SettlersDisplay).node_for(unit.id)
	var figures: Array[Node] = shown.get_node("Figures").find_children("*", "MeshInstance3D", true, false)
	assert_int(figures.size()).is_equal(4)
	assert_bool((shown.get_node("Figures") as Node3D).visible).is_true()
	var walk: float = (figures[0] as MeshInstance3D).get_instance_shader_parameter(&"walk")
	assert_float(walk).is_greater(0.0)
	assert_float(shown.position.z).is_greater(0.5)

	var panel: SettlersPanel = scene.get_node("Interface/ControlBar/%SettlersPanel")
	assert_bool(panel.visible).is_false()
	(scene.get_node("Interface/ControlBar/%PortMenu/%PortPanel") as PortPanel).select(unit.port_id)
	assert_bool(panel.visible).is_true()
	var row: SettlersRow = panel.row_for(unit.id)
	assert_bool(row.button_for(Goods.GOLD).button_pressed).is_true()
	assert_bool(row.button_for(Goods.FURS).visible).is_false()
	row.button_for(Goods.WOOD).pressed.emit()
	await await_millis(200)
	assert_bool(row.button_for(Goods.WOOD).button_pressed).is_true()
	assert_str((row.get_node("Status") as Label).text).contains("Bois dans")
	assert_str((row.get_node("Name") as Button).text).contains("Niv. 1")
	assert_str((row.get_node("Name") as Button).tooltip_text).contains(
		"0/%d" % Balance.new().settlers_level_experience[0]
	)
	(scene.get_node("Interface/ControlBar/%PortMenu/%PortPanel") as PortPanel).select(0)
	assert_bool(panel.visible).is_false()


func test_busy_settlers_are_shown_at_work_beside_their_building_site() -> void:
	var simulation := Simulation.new(
		MatchConfig.create([Faction.FRENCH], [Vector2(-60, 0)], 1000, SeaMap.open_sea(), [Vector2.ZERO])
	)
	var host := MatchHost.new(simulation)
	var client := LocalMatchClient.new(host, 1)
	var scene: MatchScene = (load("res://game/match_scene.tscn") as PackedScene).instantiate()
	scene.setup(client, SeaMap.open_sea())
	var root: Node = auto_free(Node.new())
	for node: Node in [client, scene, host]:
		root.add_child(node)
	add_child(root)
	await await_millis(100)
	var unit: Settlers = simulation.view_for(1).settlers.values()[0]
	var shown: SettlersNode = (scene.get_node("SettlersDisplay") as SettlersDisplay).node_for(unit.id)
	assert_bool(shown.is_working()).is_false()

	for goods: int in Goods.ALL:
		simulation._state.ports[unit.port_id].stockpile[goods] = 9
	client.send_order(BuildingSystem.build_order(unit.id, Building.TOWER, Vector2(14, 0)))
	simulation.advance(6.0)
	await await_millis(800)
	assert_bool(shown.is_working()).is_true()
	assert_bool((shown.get_node("Figures") as Node3D).visible).is_true()
	assert_float(shown.position.length()).is_greater(3.0)
	simulation.advance(Balance.new().building_time + 1.0)
	await await_millis(200)
	assert_bool(shown.is_working()).is_false()


func test_each_resource_has_its_own_gesture_and_building_uses_a_hammer() -> void:
	var expected: Dictionary[int, SettlersNode.Task] = {
		Goods.WOOD: SettlersNode.Task.AXE,
		Goods.STONE: SettlersNode.Task.PICK,
		Goods.GOLD: SettlersNode.Task.PICK,
		Goods.FOOD: SettlersNode.Task.SCYTHE,
		Goods.SPICES: SettlersNode.Task.BASKET,
		Goods.FURS: SettlersNode.Task.GUN,
		Goods.NONE: SettlersNode.Task.HAMMER,
	}
	assert_array(SettlersNode.TASKS.keys()).contains_exactly_in_any_order(Goods.NATURAL)
	var node: SettlersNode = _settlers_node()
	for goods: int in expected:
		node.show_work(Vector3.ZERO, Vector2.RIGHT, goods)
		assert_int(node.task()).is_equal(expected[goods])
		for figure: MeshInstance3D in _figures(node):
			var task: Variant = figure.get_instance_shader_parameter(&"task")
			# Un nombre à virgule serait mal lu par le shader.
			assert_int(typeof(task)).is_equal(TYPE_INT)
			assert_int(task).is_equal(expected[goods])


func test_the_load_on_their_back_is_what_they_bring_home() -> void:
	var node: SettlersNode = _settlers_node()
	for goods: int in Goods.NATURAL:
		node.show_state(Vector3.ZERO, goods, false)
		for figure: MeshInstance3D in _figures(node):
			assert_float(figure.get_instance_shader_parameter(&"carry")).is_equal(1.0)
			assert_int(typeof(figure.get_instance_shader_parameter(&"cargo"))).is_equal(TYPE_INT)
			assert_int(figure.get_instance_shader_parameter(&"cargo")).is_equal(goods)
	node.show_work(Vector3.ZERO, Vector2.RIGHT, Goods.WOOD)
	for figure: MeshInstance3D in _figures(node):
		assert_float(figure.get_instance_shader_parameter(&"carry")).is_equal(0.0)


func test_a_fallen_settler_stays_where_it_fell() -> void:
	var node: SettlersNode = _settlers_node()
	var last: MeshInstance3D = _figures(node)[3]
	var place: Vector3 = last.global_position
	node.show_count(3)
	assert_int(node.standing_count()).is_equal(3)
	node.position += Vector3(30, 0, 0)
	assert_vector(last.global_position).is_equal_approx(place, Vector3.ONE * 0.01)
	node.show_count(4)
	assert_bool(last.top_level).is_false()
	assert_bool(last.visible).is_true()


func _settlers_node() -> SettlersNode:
	var node: SettlersNode = auto_free(SettlersDisplay.SETTLERS_SCENE.instantiate())
	add_child(node)
	node.set_faction(Faction.FRENCH)
	return node


func _figures(node: SettlersNode) -> Array[Node]:
	return node.get_node("Figures").find_children("*", "MeshInstance3D", true, false)
