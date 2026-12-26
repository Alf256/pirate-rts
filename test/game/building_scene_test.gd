extends GdUnitTestSuite
## Du bouton d'un bâtiment au bâtiment visible, là où le joueur l'a posé.

const PLACE: Vector2 = Vector2(12, 5)


class SilentClient:
	extends MatchClient

	func send_order(_order: Order) -> void:
		pass


func test_a_unit_builds_from_the_bar_and_the_building_appears() -> void:
	var balance := Balance.new()
	balance.building_time = 0.6
	balance.starting_stockpile = 0
	balance.starting_wood = 0
	var simulation := Simulation.new(MatchConfig.create(
		[Faction.FRENCH], [Vector2(-60, 0)], 1000, SeaMap.open_sea(), [Vector2.ZERO]
	), balance)
	TestMaps.open_everything(simulation)
	var host := MatchHost.new(simulation)
	var client := LocalMatchClient.new(host, 1)
	var scene: MatchScene = TestMatchScene.create()
	scene.setup(client, SeaMap.open_sea())
	var root: Node = auto_free(Node.new())
	for node: Node in [client, scene, host]:
		root.add_child(node)
	add_child(root)
	await await_millis(200)

	var port: Port = simulation.view_for(1).own_ports()[0]
	(scene.get_node("Interface/ControlBar/%PortMenu/%PortPanel") as PortPanel).select(port.id)
	var unit: Settlers = simulation.view_for(1).settlers_of(port.id)[0]
	var row: SettlersRow = (scene.get_node("Interface/ControlBar/%SettlersPanel") as SettlersPanel).row_for(unit.id)
	var button: ActionButton = (scene.get_node("Interface/ControlBar/%PortMenu/%PortActions") as PortActions).button_for(
		BuildingSystem.ORDERS[Building.DISTILLERY]
	)
	assert_bool(button.disabled).is_true()
	assert_str(button.tooltip_text).contains("Il manque 2 bois, 1 pierre")

	# En plus du bois gardé pour la première scierie.
	simulation._state.ports[port.id].stockpile = {Goods.WOOD: 4, Goods.STONE: 1}
	await await_millis(150)
	assert_bool(button.disabled).is_false()
	button.pressed.emit()
	assert_bool(scene.get_node("BuildingPlacement").visible).is_true()
	_click(scene, PLACE)
	assert_bool(scene.get_node("BuildingPlacement").visible).is_false()
	# Le trajet commencé se termine d'abord.
	simulation.advance(simulation.view_for(1).settlers_of(port.id)[0].time_left)
	await await_millis(200)
	assert_str((row.get_node("Status") as Label).text).contains("Distillerie dans")
	var shown: PortNode = (scene.get_node("PortDisplay") as PortDisplay).node_for(port.id)
	assert_object(shown.building_model(Building.DISTILLERY)).is_null()
	simulation.advance(PLACE.length() / balance.settlers_speed + balance.building_time)
	await await_millis(200)
	var model: Node3D = shown.building_model(Building.DISTILLERY)
	assert_object(model).is_not_null()
	assert_vector(Vector2(model.global_position.x, model.global_position.z)).is_equal_approx(
		PLACE, Vector2.ONE * 0.2
	)
	var actions: PortActions = scene.get_node("Interface/ControlBar/%PortMenu/%PortActions")
	assert_object(actions.button_for(BuildingSystem.ORDERS[Building.DISTILLERY])).is_null()
	assert_object(actions.button_for(PortActions.UPGRADES[Building.DISTILLERY])).is_not_null()


func test_an_extension_is_ordered_at_once_without_choosing_a_place() -> void:
	var state := Match.new(Balance.new(), 1000)
	state.add_player(1, Faction.FRENCH)
	var port: Port = state.add_port(1, Vector2.ZERO)
	var unit: Settlers = state.settlers_of(port)[0] if not state.settlers_of(port).is_empty() else state.add_settlers(port)
	port.stockpile = {Goods.WOOD: 4, Goods.FURS: 1}
	var actions: PortActions = auto_free(preload("res://game/ports/port_actions.tscn").instantiate())
	add_child(actions)
	var orders: Array[Order] = []
	var places: Array[int] = []
	actions.order_given.connect(func(order: Order) -> void: orders.append(order))
	actions.place_wanted.connect(func(building: int, _unit: int) -> void: places.append(building))
	actions.show_view(PlayerView.capture(state, 1))
	actions.show_selected(port.id)
	actions.set_builder(unit.id)
	actions.show_group(PortActions.Group.EXTEND)
	actions.button_for(BuildingSystem.ORDERS[Building.WAREHOUSE]).pressed.emit()
	assert_array(places).is_empty()
	assert_int(orders.size()).is_equal(1)
	assert_str(orders[0].type).is_equal(BuildingSystem.ORDERS[Building.WAREHOUSE])


func test_every_faction_has_its_own_buildings() -> void:
	var balance := Balance.new()
	var scenes: Array[PackedScene] = []
	for faction: int in FactionModels.PORTS:
		for building: int in Building.of_faction(faction):
			if building == Building.LIGHTHOUSE:
				continue  # Il attend ses modèles (#247).
			# Les deux scieries d'un port se ressemblent.
			for copy: int in 1 if building == Building.SAWMILL else balance.building_limit(building):
				scenes.append(FactionModels.building_scene(building, faction, copy))
	for scene: PackedScene in scenes:
		assert_int(scenes.count(scene)).is_equal(1)


## L'effet se lit avant de payer.
func test_a_building_shows_its_front_wherever_the_shore_is() -> void:
	var map: SeaMap = CaribbeanMap.create()
	for port: Vector2 in map.start_ports:
		for building: int in Building.NAMES:
			if building == Building.SHIPYARD:
				continue  # Sa cale regarde l'eau.
			var yaw: float = PortDisplay.building_yaw(map, building, port + PLACE)
			var front: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, yaw)
			var to_camera := Vector3(MatchCamera.OFFSET.x, 0.0, MatchCamera.OFFSET.z).normalized()
			assert_float(front.dot(to_camera)).is_greater(0.9)


func test_the_tavern_tells_both_its_effects() -> void:
	var state := Match.new(Balance.new(), 1000)
	state.add_player(1, Faction.PIRATE)
	var port: Port = state.add_port(1, Vector2.ZERO)
	var actions: PortActions = auto_free(
		(load("res://game/ports/port_actions.tscn") as PackedScene).instantiate()
	)
	add_child(actions)
	actions.show_view(PlayerView.capture(state, 1))
	actions.show_selected(port.id)
	assert_str(
		actions.button_for(BuildingSystem.ORDERS[Building.TAVERN]).tooltip_text
	).contains("recrute").contains("offre une recrue").contains("aborde 25 % plus vite")
	assert_str(BarracksMenu.describe(state.balance, Building.TAVERN, 3, Faction.PIRATE)).contains(
		"3 d'avance"
	).contains("55 %")


func test_the_menu_only_offers_the_unique_building_of_its_faction() -> void:
	var effects: Dictionary[int, String] = {
		Building.FUR_HOUSE: "20 points de plus pour chaque fourrure",
		Building.ROYAL_ARSENAL: "Tout module y coûte 1 ressource de moins",
		Building.MISSION: "mine d'or de ce port produit 25 % plus vite",
		Building.MINT: "1 or remplace 2 ressources manquantes",
		Building.WRECKERS_LIGHT: "moins de 120 unités sont 20 % plus lents",
	}
	for faction: int in [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]:
		var state := Match.new(Balance.new(), 1000)
		state.add_player(1, faction)
		var port: Port = state.add_port(1, Vector2.ZERO)
		var actions: PortActions = auto_free(
			(load("res://game/ports/port_actions.tscn") as PackedScene).instantiate()
		)
		add_child(actions)
		actions.show_view(PlayerView.capture(state, 1))
		actions.show_selected(port.id)
		for building: int in Building.UNIQUE:
			var button: ActionButton = actions.button_for(BuildingSystem.ORDERS[building])
			if Building.UNIQUE[building] == faction:
				assert_str(button.tooltip_text).contains(effects[building]).contains("Prix")
			else:
				assert_object(button).is_null()


func test_the_building_follows_the_pointer_and_only_fits_free_ground() -> void:
	var state := Match.new(Balance.new(), 1000)
	state.add_player(1, Faction.ENGLISH)
	var port: Port = state.add_port(1, Vector2.ZERO)
	port.add_building(Building.TOWER, Vector2(-12, 0))
	var client: SilentClient = auto_free(SilentClient.new())
	var scene: MatchScene = auto_free(TestMatchScene.create())
	scene.setup(client, SeaMap.open_sea())
	add_child(scene)
	client.view_received.emit(PlayerView.capture(state, 1))
	await await_idle_frame()
	var placement: BuildingPlacement = scene.get_node("BuildingPlacement")
	var orders: Array[Order] = []
	placement.order_given.connect(func(order: Order) -> void: orders.append(order))
	var refusals: Array[String] = []
	placement.refused.connect(func(reason: String) -> void: refusals.append(reason))
	var unit: Settlers = state.settlers.values()[0]

	placement.start(Building.DISTILLERY, unit.id)
	for blocked: Vector2 in [Vector2.ZERO, Vector2(-11, 1), Vector2(60, 0)]:
		_click(scene, blocked)
	assert_array(orders).is_empty()
	assert_array(refusals).has_size(3)
	assert_bool(placement.visible).is_true()
	_click(scene, PLACE)
	assert_array(orders).has_size(1)
	assert_vector(orders[0].target).is_equal_approx(PLACE, Vector2.ONE * 0.2)
	assert_bool(placement.visible).is_false()

	placement.start(Building.DISTILLERY, unit.id)
	_click(scene, PLACE, MOUSE_BUTTON_RIGHT)
	assert_bool(placement.visible).is_false()
	assert_array(orders).has_size(1)


## Une scierie montre d'avance ce qu'elle coupera.
func test_the_trees_a_sawmill_will_cut_light_up_while_it_is_placed() -> void:
	var map := SeaMap.open_sea()
	var grove: Vector2 = PLACE + Vector2(8, 0)
	for index: int in 6:
		map.planted.append(grove + Vector2(0, 2 * index))
	var far := Vector2(-25, -20)
	var state := Match.new(Balance.new(), 1000, map)
	state.add_player(1, Faction.FRENCH)
	state.add_port(1, Vector2.ZERO)
	var client: SilentClient = auto_free(SilentClient.new())
	var scene: MatchScene = auto_free(TestMatchScene.create())
	scene.setup(client, map)
	add_child(scene)
	client.view_received.emit(PlayerView.capture(state, 1))
	await await_idle_frame()
	var placement: BuildingPlacement = scene.get_node("BuildingPlacement")
	var orders: Array[Order] = []
	placement.order_given.connect(func(order: Order) -> void: orders.append(order))
	var refusals: Array[String] = []
	placement.refused.connect(func(reason: String) -> void: refusals.append(reason))
	var unit: Settlers = state.settlers.values()[0]
	placement.start(Building.SAWMILL, unit.id)
	_click(scene, far)
	assert_array(refusals).contains_exactly([Sawmill.NO_TREES])
	assert_int(placement._trees.multimesh.instance_count).is_equal(0)
	placement._follow((scene.get_node("MatchCamera") as Camera3D).unproject_position(
		MapSpace.to_scene(PLACE)
	))
	assert_bool(placement._trees.is_visible_in_tree()).is_true()
	assert_int(placement._trees.multimesh.instance_count).is_equal(6)
	_click(scene, PLACE)
	assert_array(orders).has_size(1)
	assert_str(orders[0].type).is_equal(BuildingSystem.ORDERS[Building.SAWMILL])
	# Une maison n'éclaire aucun arbre.
	placement.start(Building.DISTILLERY, unit.id)
	assert_bool(placement._trees.is_visible_in_tree()).is_false()


func test_the_wheel_turns_the_building_instead_of_zooming() -> void:
	var state := Match.new(Balance.new(), 1000)
	state.add_player(1, Faction.ENGLISH)
	state.add_port(1, Vector2.ZERO)
	var client: SilentClient = auto_free(SilentClient.new())
	var scene: MatchScene = auto_free(TestMatchScene.create())
	scene.setup(client, SeaMap.open_sea())
	add_child(scene)
	client.view_received.emit(PlayerView.capture(state, 1))
	await await_idle_frame()
	var placement: BuildingPlacement = scene.get_node("BuildingPlacement")
	var camera: MatchCamera = scene.get_node("MatchCamera")
	var orders: Array[Order] = []
	placement.order_given.connect(func(order: Order) -> void: orders.append(order))
	var unit: Settlers = state.settlers.values()[0]
	for building: int in [Building.DISTILLERY, Building.SHIPYARD]:
		placement.start(building, unit.id)
		_click(scene, PLACE, MOUSE_BUTTON_WHEEL_UP)
		var before: float = placement._ghost.rotation.y
		for button: MouseButton in [
			MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_DOWN,
		]:
			_click(scene, PLACE, button)
		var turned: float = 3.0 * Building.TURN_ANGLE if building == Building.DISTILLERY else 0.0
		assert_float(angle_difference(placement._ghost.rotation.y, before)).is_equal_approx(
			turned, 0.001
		)
		if building == Building.DISTILLERY:
			_click(scene, PLACE)
	assert_int(orders[0].goods).is_equal(Building.TURNS - 2)
	assert_float(camera._wanted_size).is_equal(0.0)
	placement.stop()
	_click(scene, PLACE, MOUSE_BUTTON_WHEEL_UP)
	assert_float(camera._wanted_size).is_greater(0.0)


func test_a_scaffold_holds_the_place_of_a_building_until_it_is_finished() -> void:
	var state := Match.new(Balance.new(), 1000)
	state.add_player(1, Faction.SPANISH)
	var port: Port = state.add_port(1, Vector2.ZERO)
	var unit: Settlers = state.settlers.values()[0]
	unit.building = Building.DISTILLERY
	unit.building_place = PLACE
	unit.building_turn = 6
	var display: PortDisplay = auto_free(PortDisplay.new())
	add_child(display)
	display.setup(SeaMap.open_sea(), func(_point: Vector2) -> float: return 1.0)
	display.show_view(PlayerView.capture(state, 1))
	var shown: PortNode = display.node_for(port.id)
	assert_bool(shown.has_worksite(unit.id)).is_true()
	var scaffold: Vector3 = (shown._sites[unit.id] as Node3D).global_position
	var yaw: float = (shown._sites[unit.id] as Node3D).rotation.y
	var usual: float = PortDisplay.building_yaw(
		SeaMap.open_sea(), Building.DISTILLERY, PLACE
	)
	assert_float(angle_difference(usual, yaw)).is_equal_approx(PI / 2.0, 0.001)
	assert_vector(scaffold).is_equal_approx(Vector3(PLACE.x, 1.0, PLACE.y), Vector3.ONE * 0.01)
	unit.building = Building.NONE
	port.add_building(Building.DISTILLERY, PLACE, 6)
	display.show_view(PlayerView.capture(state, 1))
	assert_bool(shown.has_worksite(unit.id)).is_false()
	var house: Node3D = shown.building_model(Building.DISTILLERY)
	assert_vector(house.global_position).is_equal(scaffold)
	assert_float(house.rotation.y).is_equal_approx(yaw, 0.001)
	port.building_levels[0] = 3
	display.show_view(PlayerView.capture(state, 1))
	assert_float(shown.building_model(Building.DISTILLERY).rotation.y).is_equal_approx(yaw, 0.001)


func _click(scene: MatchScene, point: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var camera: Camera3D = scene.get_node("MatchCamera")
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = button
		click.pressed = pressed
		click.position = camera.unproject_position(MapSpace.to_scene(point))
		get_viewport().push_input(click, true)
