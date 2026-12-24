extends GdUnitTestSuite
## Du menu « Bâtir » au bâtiment visible dans le port.


func test_a_unit_builds_from_the_menu_and_the_building_appears() -> void:
	var balance := Balance.new()
	balance.building_time = 0.6
	balance.starting_stockpile = 0
	var simulation := Simulation.new(MatchConfig.create(
		[Faction.FRENCH], [Vector2(-60, 0)], 1000, SeaMap.open_sea(), [Vector2.ZERO]
	), balance)
	var host := MatchHost.new(simulation)
	var client := LocalMatchClient.new(host, 1)
	var scene: MatchScene = (load("res://game/match_scene.tscn") as PackedScene).instantiate()
	scene.setup(client, SeaMap.open_sea())
	var root: Node = auto_free(Node.new())
	for node: Node in [client, scene, host]:
		root.add_child(node)
	add_child(root)
	await await_millis(200)

	var port: Port = simulation.view_for(1).own_ports()[0]
	(scene.get_node("Interface/PortPanel") as PortPanel).selected.emit(port.id)
	var unit: Settlers = simulation.view_for(1).settlers_of(port.id)[0]
	var row: SettlersRow = (scene.get_node("Interface/SettlersPanel") as SettlersPanel).row_for(unit.id)
	var menu: PopupMenu = row.build_menu()
	var index: int = menu.get_item_index(Building.WAREHOUSE)
	assert_bool(menu.is_item_disabled(index)).is_true()
	assert_str(menu.get_item_text(index)).contains("il manque 2 bois, 1 fourrure")

	simulation._state.ports[port.id].stockpile = {Goods.WOOD: 2, Goods.FURS: 1}
	await await_millis(150)
	assert_bool(menu.is_item_disabled(index)).is_false()
	menu.id_pressed.emit(Building.WAREHOUSE)
	await await_millis(200)
	assert_str((row.get_node("Status") as Label).text).contains("Entrepôt dans")
	var shown: PortNode = (scene.get_node("PortDisplay") as PortDisplay).node_for(port.id)
	assert_object(shown.building_model(Building.WAREHOUSE)).is_null()
	await await_millis(900)
	assert_object(shown.building_model(Building.WAREHOUSE)).is_not_null()
	assert_str(menu.get_item_text(index)).contains("déjà construit")


func test_every_faction_has_its_own_buildings() -> void:
	for building: int in Building.ALL:
		assert_int(FactionModels.BUILDINGS[building].size()).is_equal(FactionModels.PORTS.size())
