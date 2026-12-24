extends GdUnitTestSuite
## Du bouton d'un bâtiment au bâtiment visible dans le port.


func test_a_unit_builds_from_the_bar_and_the_building_appears() -> void:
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
	var port_id: int = simulation.view_for(1).own_ports()[0].id
	simulation._state.ports[port_id].cleared_plots = 1
	await await_millis(200)

	var port: Port = simulation.view_for(1).own_ports()[0]
	(scene.get_node("Interface/ControlBar/%PortPanel") as PortPanel).select(port.id)
	var unit: Settlers = simulation.view_for(1).settlers_of(port.id)[0]
	var row: SettlersRow = (scene.get_node("Interface/ControlBar/%SettlersPanel") as SettlersPanel).row_for(unit.id)
	var button: ActionButton = (scene.get_node("Interface/ControlBar/%PortActions") as PortActions).button_for(
		BuildingSystem.ORDERS[Building.WAREHOUSE]
	)
	assert_bool(button.disabled).is_true()
	assert_str(button.tooltip_text).contains("Il manque 2 bois, 1 fourrure")

	simulation._state.ports[port.id].stockpile = {Goods.WOOD: 2, Goods.FURS: 1}
	await await_millis(150)
	assert_bool(button.disabled).is_false()
	button.pressed.emit()
	await await_millis(200)
	assert_str((row.get_node("Status") as Label).text).contains("Entrepôt dans")
	var shown: PortNode = (scene.get_node("PortDisplay") as PortDisplay).node_for(port.id)
	assert_object(shown.building_model(Building.WAREHOUSE)).is_null()
	await await_millis(900)
	assert_object(shown.building_model(Building.WAREHOUSE)).is_not_null()
	assert_str((button.get_node("Content/Note") as Label).text).is_equal("construit")


func test_every_faction_has_its_own_buildings() -> void:
	var balance := Balance.new()
	var scenes: Array[PackedScene] = []
	for faction: int in FactionModels.PORTS:
		for building: int in Building.ALL:
			for copy: int in balance.building_limit(building):
				scenes.append(FactionModels.building_scene(building, faction, copy))
				assert_int(PortNode.BUILDING_PLACES[building].size()).is_equal(
					balance.building_limit(building)
				)
	assert_int(scenes.size()).is_equal(FactionModels.PORTS.size() * balance.max_plots())
	for scene: PackedScene in scenes:
		assert_int(scenes.count(scene)).is_equal(1)
	assert_int(PortNode.STUMP_PLACES.size()).is_equal(balance.max_plots())


func test_houses_and_free_plots_never_share_a_place() -> void:
	var port: PortNode = auto_free(PortDisplay.PORT_SCENE.instantiate())
	add_child(port)
	port.set_faction(Faction.ENGLISH)
	port.face(Vector2.RIGHT, func(_point: Vector2) -> float: return 1.0)
	var buildings: Array[int] = [Building.TOWER, Building.HOUSE, Building.HOUSE]
	port.show_buildings(buildings)
	port.show_free_plots(2)
	var shown: Array = port._stumps.map(func(stump: Node3D) -> bool: return stump.visible)
	assert_array(shown).is_equal([false, false, true, true, false])
	assert_float(port._models[1].global_position.y).is_equal_approx(1.0, 0.01)
	assert_float(
		port._models[1].global_position.distance_to(port._models[2].global_position)
	).is_greater(3.0)


func test_a_scaffold_holds_the_place_of_a_building_until_it_is_finished() -> void:
	var port: PortNode = auto_free(PortDisplay.PORT_SCENE.instantiate())
	add_child(port)
	port.set_faction(Faction.SPANISH)
	port.face(Vector2.RIGHT, func(_point: Vector2) -> float: return 1.0)
	var unit := Settlers.new()
	unit.id = 5
	unit.building = Building.HOUSE
	var units: Array[Settlers] = [unit]
	port.show_worksites(units)
	port.show_free_plots(2)
	var scaffold: Node3D = port._sites[unit.id]
	var workers: Transform3D = port.worksite(unit, 6.0)
	assert_float(workers.origin.distance_to(scaffold.global_position)).is_between(0.5, 3.0)
	assert_float(workers.basis.x.dot(scaffold.global_position - workers.origin)).is_greater(0.0)
	# Il occupe un des deux terrains : une seule souche reste visible.
	assert_int(port._stumps.filter(func(stump: Node3D) -> bool: return stump.visible).size()).is_equal(1)

	unit.building = Building.NONE
	var buildings: Array[int] = [Building.HOUSE]
	port.show_buildings(buildings)
	port.show_worksites(units)
	assert_bool(port._sites.is_empty()).is_true()
	assert_vector(port.building_model(Building.HOUSE).position).is_equal(scaffold.position)
