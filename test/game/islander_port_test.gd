extends GdUnitTestSuite
## El pueblo à l'écran, seul, agrandi, puis pris par un autre camp.

const PORT: Vector2 = Vector2.ZERO

var _state: Match
var _simulation: Simulation
var _ports: PortDisplay


func before_test() -> void:
	var map := SeaMap.open_sea()
	map.islands = [PackedVector2Array([
		Vector2(-80, -80), Vector2(0, -80), Vector2(0, 80), Vector2(-80, 80),
	])]
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.ISLANDER, Faction.FRENCH], [Vector2(40, 0), Vector2(60, 0)], 1000, map,
		[PORT, Vector2(-60, 0)]
	))
	_state = _simulation._state
	_ports = auto_free(PortDisplay.new())
	add_child(_ports)
	_ports.setup(map, func(_point: Vector2) -> float: return 1.0)


func test_the_village_is_painted_and_inked() -> void:
	_show()
	var parts: Array[Node] = _village().find_children("*", "MeshInstance3D", true, false).filter(
		func(part: MeshInstance3D) -> bool:
			return part.get_surface_override_material_count() == 2 and (
				part.get_surface_override_material(0) == FactionModels.TOON["toon"]
				and part.get_surface_override_material(1) == FactionModels.TOON["ink"]
			)
	)
	assert_array(parts).is_not_empty()


func test_a_village_grows_and_extends_without_a_pirate_tower() -> void:
	var port: Port = _state.ports_of(1)[0]
	port.level = Balance.MAX_LEVEL
	port.add_building(
		Building.WAREHOUSE, PortExtension.place_of(_state.map, PORT, Building.WAREHOUSE)
	)
	_show()
	assert_array(_village().find_children(PortCannon.NODE_NAME, "", true, false)).is_empty()
	assert_object(_village().building_model(Building.WAREHOUSE)).is_not_null()


func test_every_level_adds_huts_to_the_village_and_its_granary() -> void:
	var port: Port = _state.ports_of(1)[0]
	port.add_building(Building.WAREHOUSE, Vector2(-30, 20))
	for level: int in range(1, Balance.MAX_LEVEL + 1):
		port.level = level
		port.building_levels[0] = level
		_show()
		for model: Node3D in [
			_village().get_node("Body"), _village().building_model(Building.WAREHOUSE),
		]:
			var details: Array[Node] = model.find_children("Level?", "", false, false)
			assert_array(details).has_size(level - 1)
			for detail: Node in details:
				assert_str(detail.scene_file_path).contains("/islander_")


func test_works_of_a_village_look_like_its_huts() -> void:
	var port: Port = _state.ports_of(1)[0]
	port.add_building(Building.WAREHOUSE, Vector2(-30, 20))
	for place: Vector2 in [port.position, Vector2(-30, 20)]:
		TestMaps.start_works(_state, port, Worksite.Kind.UPGRADE, place)
	TestMaps.start_works(
		_state, port, Worksite.Kind.BUILDING, Vector2(-40, -30), Building.SAWMILL
	)
	_show()
	assert_int(_state.worksites.size()).is_equal(3)
	for site_id: int in _state.worksites:
		var site: Node3D = _village().worksite_model(site_id)
		assert_str(site.scene_file_path).contains("/islander_")
		assert_array(site.find_children("stage_*", "", true, false)).is_not_empty()


func test_a_village_builds_its_storehouse_without_a_quay() -> void:
	TestMaps.start_works(
		_state, _state.ports_of(1)[0], Worksite.Kind.BUILDING,
		PortExtension.place_of(_state.map, PORT, Building.WAREHOUSE), Building.WAREHOUSE
	)
	_show()
	assert_array(_village().find_children("Floor", "", true, false)).is_empty()


func test_a_taken_village_keeps_its_granary_in_town() -> void:
	var village: Port = _state.ports_of(1)[0]
	village.add_building(Building.WAREHOUSE, Vector2(-30, 20))
	village.building_levels[0] = 3
	_show()
	village.owner_id = 2
	_show()
	assert_str(_village().building_model(Building.WAREHOUSE).scene_file_path).is_equal(
		FactionModels.VILLAGE[Building.WAREHOUSE].resource_path
	)
	assert_array(_village().building_model(Building.WAREHOUSE).find_children(
		"Level?", "", false, false
	)).has_size(2)


func test_the_menu_of_a_village_has_no_group_to_extend_it() -> void:
	var menu: PortActions = auto_free(
		(load("res://game/ports/port_actions.tscn") as PackedScene).instantiate()
	)
	add_child(menu)
	menu.show_view(_simulation.view_for(1))
	menu.show_selected(_state.ports_of(1)[0].id)
	assert_bool(menu._offers.has(PortActions.Group.EXTEND)).is_false()
	for key: StringName in [
		PortActions.UPGRADE_PORT, BuildingSystem.ORDERS[Building.WAREHOUSE],
	]:
		assert_object(menu.button_for(key)).is_not_null()
	var asked: Array = []
	menu.place_wanted.connect(func(building: int, _port: int) -> void: asked.append(building))
	menu._on_order_given(BuildingSystem.build_order(
		_state.ports_of(1)[0].id, Building.WAREHOUSE, Vector2.ZERO
	))
	assert_array(asked).contains_exactly([Building.WAREHOUSE])


func test_the_slip_holds_an_outrigger_and_never_a_xebec() -> void:
	var port: Port = _state.ports_of(1)[0]
	port.build_duration = 10.0
	port.build_time_left = 2.0
	_show()
	var scenes: Array = _village().slip().get_children().map(
		func(part: Node) -> String: return part.scene_file_path
	)
	assert_array(scenes).contains_exactly([
		ShipModels.SLIPS[ShipModels.Look.OUTRIGGER].resource_path,
		ShipModels.SCENES[ShipModels.Look.OUTRIGGER].resource_path,
	])


func test_the_loggers_have_one_hut_and_no_fence() -> void:
	var port: Port = _state.ports_of(1)[0]
	port.add_building(Building.SAWMILL, Vector2(-30, 30))
	port.building_levels[0] = 3
	port.building_reserves[0] = 1
	_show()
	var camp: Node3D = _village().building_model(Building.SAWMILL)
	for title: String in [PortNode.SAWYER, PortNode.FENCE, PortNode.WIDE_FENCE]:
		assert_bool(camp.has_node(title)).is_false()
	assert_bool(camp.has_node("%s1" % PortNode.RESERVE)).is_true()


func test_a_village_and_a_fort_can_change_hands() -> void:
	var village: Port = _state.ports_of(1)[0]
	var fort: Port = _state.ports_of(2)[0]
	fort.level = Balance.MAX_LEVEL
	fort.add_building(Building.FORT, fort.position)
	fort.add_building(Building.MISSION, Vector2(-60, 25))
	_show()
	village.owner_id = 2
	fort.owner_id = 1
	_show()
	assert_object(_village()).is_not_null()
	assert_object(_ports.node_for(fort.id).building_model(Building.FORT)).is_not_null()


func test_every_borrowed_look_exists() -> void:
	for faction: int in Lobby.FACTIONS:
		for building: int in Building.NAMES:
			if building == Building.HOUSE:
				continue
			assert_object(Portraits.building(building, faction)).is_not_null()
		var ship: Node3D = auto_free(ShipModels.create(
			ShipModels.look_of(ShipType.of_faction(faction), faction, ShipClass.SMALL), faction
		))
		assert_object(ship).is_not_null()


func test_islanders_have_no_logbook() -> void:
	var scene: MatchScene = auto_free(TestMatchScene.create())
	var client: MatchClient = auto_free(MatchClient.new())
	add_child(client)
	scene.setup(client, _state.map)
	add_child(scene)
	var skills: SkillsScreen = scene.get_node("Interface/SkillsScreen")
	skills.is_proposed = false
	client.view_received.emit(_simulation.view_for(1))
	assert_bool(skills.is_open()).is_false()
	skills.toggle()
	assert_bool(skills.is_open()).is_false()


func _show() -> void:
	_ports.show_view(_simulation.view_for(1))


func _village() -> PortNode:
	return _ports.node_for(_state.ports.values().filter(
		func(port: Port) -> bool: return port.position == PORT
	)[0].id)
