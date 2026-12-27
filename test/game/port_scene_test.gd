extends GdUnitTestSuite
## Vérifie les clics sur un port, jusqu'à l'affichage.


func test_right_click_on_the_port_opens_the_exchange_on_arrival() -> void:
	var scene: MatchScene = _merchant_scene([Goods.GOLD, Goods.SPICES, Goods.WOOD])
	await await_millis(200)
	var ship: ShipNode = (scene.get_node("FleetDisplay") as FleetDisplay).node_for(1)
	var port: PortNode = (scene.get_node("PortDisplay") as PortDisplay).node_for(2)
	var panel: ExchangePanel = scene.get_node("Interface/ExchangePanel")
	var cargo: Node3D = ship.get_node("Cargo")
	_click(ship, MOUSE_BUTTON_LEFT)
	_click(port, MOUSE_BUTTON_RIGHT)
	# Le navire tourne puis approche : environ trois secondes.
	await await_millis(4500)
	assert_bool(panel.visible).is_true()
	assert_bool(panel.stock_tile(Goods.FURS).disabled).is_true()
	panel.stock_tile(Goods.GOLD).pressed.emit()
	await await_millis(300)
	assert_bool(cargo.visible).is_true()
	assert_int(panel.hold_tiles()[0].goods).is_equal(Goods.GOLD)
	panel.hold_tiles()[0].pressed.emit()
	await await_millis(300)
	assert_bool(cargo.visible).is_false()
	(scene.get_node("OrderInput") as OrderInput).move_selected_to(Vector2(80, 80))
	await await_millis(300)
	assert_bool(panel.visible).is_false()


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
	var scene: MatchScene = TestMatchScene.create()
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
	var kept: int = balance.sawmill_cost[Goods.WOOD]
	host._simulation._state.ports[2].stockpile[Goods.WOOD] = kept
	for goods: int in balance.ship_cost:
		for unit: int in balance.ship_cost[goods]:
			host._simulation._state.ports[2].add_goods(goods)
	await await_millis(200)
	assert_bool(build.disabled).is_false()
	assert_str(totals.text_for(Goods.WOOD)).is_equal(str(wood + kept))
	build.pressed.emit()
	await await_millis(200)
	var label: Label3D = port.get_node("Signs/BuildLabel")
	assert_bool(label.visible).is_true()
	assert_str(label.text).contains("0:45")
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
	var scene: MatchScene = TestMatchScene.create()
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
