extends GdUnitTestSuite
## Les colons à l'écran et leur panneau, du bouton jusqu'à l'hôte.


func test_the_panel_sends_settlers_to_another_deposit_and_they_are_shown_walking() -> void:
	var map := SeaMap.open_sea()
	map.deposits.append(Deposit.create(Goods.GOLD, Vector2(0, 40)))
	map.deposits.append(Deposit.create(Goods.WOOD, Vector2(40, 0)))
	var simulation := Simulation.new(
		MatchConfig.create([Faction.FRENCH], [Vector2(-60, 0)], 1000, map, [Vector2.ZERO])
	)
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
	assert_int(shown.get_node("Figures").get_child_count()).is_equal(4)
	assert_bool((shown.get_node("Figures") as Node3D).visible).is_true()
	assert_float(shown.position.z).is_greater(0.5)

	var panel: SettlersPanel = scene.get_node("Interface/ControlBar/%SettlersPanel")
	assert_bool(panel.visible).is_false()
	(scene.get_node("Interface/ControlBar/%PortPanel") as PortPanel).select(unit.port_id)
	assert_bool(panel.visible).is_true()
	var row: SettlersRow = panel.row_for(unit.id)
	assert_bool(row.button_for(Goods.GOLD).button_pressed).is_true()
	assert_bool(row.button_for(Goods.RUM).visible).is_false()
	row.button_for(Goods.WOOD).pressed.emit()
	await await_millis(200)
	assert_bool(row.button_for(Goods.WOOD).button_pressed).is_true()
	assert_str((row.get_node("Status") as Label).text).contains("Or dans").contains("puis bois")
	assert_str((row.get_node("Name") as Button).text).contains("Niv. 1").contains(
		"0/%d" % Balance.new().settlers_level_experience[0]
	)
	(scene.get_node("Interface/ControlBar/%PortPanel") as PortPanel).select(0)
	assert_bool(panel.visible).is_false()
