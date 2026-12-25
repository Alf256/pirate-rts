extends GdUnitTestSuite
## Vérifie les clics sur un port, jusqu'à l'affichage.


func test_right_click_on_the_port_offers_goods_then_loads_the_chosen_one() -> void:
	var scene: MatchScene = _merchant_scene([Goods.GOLD, Goods.SPICES, Goods.WOOD])
	await await_millis(200)

	var ship: ShipNode = (scene.get_node("FleetDisplay") as FleetDisplay).node_for(1)
	var port: PortNode = (scene.get_node("PortDisplay") as PortDisplay).node_for(2)
	var menu: LoadingMenu = scene.get_node("Interface/LoadingMenu")
	assert_str((port.get_node("Signs/Label") as Label3D).text).contains("Or").contains("4:00")
	assert_bool((ship.get_node("Cargo") as Node3D).visible).is_false()
	_click(ship, MOUSE_BUTTON_LEFT)
	_click(port, MOUSE_BUTTON_RIGHT)
	assert_bool(menu.visible).is_true()
	assert_object(menu.button_for(Goods.WOOD)).is_null()
	assert_bool(menu.button_for(Goods.FURS).visible).is_false()
	menu.button_for(Goods.GOLD).pressed.emit()
	assert_bool(menu.visible).is_false()
	# Le navire tourne puis approche : environ trois secondes.
	await await_millis(4500)
	assert_bool((ship.get_node("Cargo") as Node3D).visible).is_true()


func test_a_single_exportable_goods_loads_without_asking() -> void:
	var scene: MatchScene = _merchant_scene([Goods.GOLD, Goods.WOOD])
	await await_millis(200)
	var ship: ShipNode = (scene.get_node("FleetDisplay") as FleetDisplay).node_for(1)
	var port: PortNode = (scene.get_node("PortDisplay") as PortDisplay).node_for(2)
	_click(ship, MOUSE_BUTTON_LEFT)
	_click(port, MOUSE_BUTTON_RIGHT)
	assert_bool((scene.get_node("Interface/LoadingMenu") as LoadingMenu).visible).is_false()
	await await_millis(4500)
	assert_bool((ship.get_node("Cargo") as Node3D).visible).is_true()


func test_a_click_elsewhere_closes_the_goods_menu() -> void:
	var scene: MatchScene = _merchant_scene([Goods.GOLD, Goods.SPICES])
	await await_millis(200)
	var ship: ShipNode = (scene.get_node("FleetDisplay") as FleetDisplay).node_for(1)
	var port: PortNode = (scene.get_node("PortDisplay") as PortDisplay).node_for(2)
	var menu: LoadingMenu = scene.get_node("Interface/LoadingMenu")
	_click(ship, MOUSE_BUTTON_LEFT)
	_click(port, MOUSE_BUTTON_RIGHT)
	assert_bool(menu.visible).is_true()
	_click(ship, MOUSE_BUTTON_LEFT)
	assert_bool(menu.visible).is_false()


func test_left_click_on_the_port_builds_then_cancels() -> void:
	var balance := Balance.new()
	balance.starting_wood = 0
	var host := MatchHost.new(Simulation.new(MatchConfig.create(
		[Faction.PIRATE],
		[Vector2(20, 20)],
		balance.target_score,
		SeaMap.open_sea(),
		[Vector2.ZERO]
	), balance))
	# Un premier abordage ouvre une deuxième place dans la flotte.
	host._simulation._state.add_score(1, balance.boarding_points)
	var client := LocalMatchClient.new(host, 1)
	var scene: MatchScene = (load("res://game/match_scene.tscn") as PackedScene).instantiate()
	scene.setup(client, SeaMap.open_sea())
	var root: Node = auto_free(Node.new())
	for node: Node in [client, scene, host]:
		root.add_child(node)
	add_child(root)
	await await_millis(200)

	var panel: PortPanel = scene.get_node("Interface/ControlBar/%PortMenu/%PortPanel")
	var port: PortNode = (scene.get_node("PortDisplay") as PortDisplay).node_for(2)
	assert_bool(panel.visible).is_false()
	_click(port, MOUSE_BUTTON_LEFT)
	assert_bool(panel.visible).is_true()
	var actions: PortActions = scene.get_node("Interface/ControlBar/%PortMenu/%PortActions")
	var build: ActionButton = actions.button_for(PortActions.SHIP)
	var totals: GoodsCounts = scene.get_node("Interface/ScorePanel/%Totals")
	var wood: int = balance.ship_cost[Goods.WOOD]
	assert_bool(build.disabled).is_true()
	assert_str(build.tooltip_text).contains("Prix : %d bois" % wood).contains("Il manque %d bois" % wood)
	assert_str(totals.text_for(Goods.WOOD)).is_equal("0")
	for goods: int in balance.ship_cost:
		for unit: int in balance.ship_cost[goods]:
			host._simulation._state.ports[2].add_goods(goods)
	await await_millis(200)
	assert_bool(build.disabled).is_false()
	assert_str(totals.text_for(Goods.WOOD)).is_equal(str(wood))
	build.pressed.emit()
	await await_millis(200)
	var label: Label3D = port.get_node("Signs/BuildLabel")
	assert_bool(label.visible).is_true()
	assert_str(label.text).contains("1:30")
	actions.button_for(PortActions.CANCEL).pressed.emit()
	await await_millis(200)
	assert_bool(label.visible).is_false()


func _merchant_scene(goods: Array[int]) -> MatchScene:
	var map: SeaMap = TestMaps.open_sea_with(goods, [Vector2.ZERO])
	var simulation := Simulation.new(
		MatchConfig.create([Faction.FRENCH], [Vector2(14, 14)], 1000, map, [Vector2.ZERO])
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
	return scene


func _click(target: Node3D, button: MouseButton) -> void:
	var viewport: Viewport = target.get_viewport()
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = button
		click.pressed = pressed
		click.position = viewport.get_camera_3d().unproject_position(target.position)
		viewport.push_input(click, true)
