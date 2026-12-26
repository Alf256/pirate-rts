extends GdUnitTestSuite
## La baleine à l'écran : son souffle, sa plongée, le filin et le clic droit.

var _simulation: Simulation
var _state: Match
var _ship: Ship
var _whale: Whale


func before_test() -> void:
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(60, 0), Vector2(900, 0)], 1000,
		SeaMap.open_sea(), [Vector2.ZERO, Vector2(900, 60)]
	))
	_state = _simulation._state
	_ship = _state.add_ship(1, Vector2(200, 0), 0.0, ShipClass.WHALER)
	_whale = Whale.new()
	_whale.id = -1
	_whale.position = Vector2(220, 0)
	_whale.home = _whale.position
	_whale.phase_left = 1000.0
	_state.whales[_whale.id] = _whale


func test_a_whale_blows_dives_then_leaps_out_of_the_water() -> void:
	var node: WhaleNode = auto_free(WhaleNode.new())
	add_child(node)
	assert_int(node.bursts(1.0).size()).is_equal(1)
	assert_float(node.bursts(1.0)[0].height).is_greater(node.bursts(1.0)[0].radius)
	assert_float(node.pose(0, 16.0).origin.y).is_less(-8.0)
	assert_array(node.bursts(16.0)).is_empty()
	assert_float(node.pose(0, 20.5).origin.y).is_less(0.0)
	node.is_breaching = true
	assert_float(node.pose(0, 20.5).origin.y).is_greater(3.0)
	assert_array(node.bursts(21.5)).is_not_empty()


## La baleine à bosse souffle large, la bleue haut et droit, le cachalot court et penché.
func test_each_breed_has_its_own_shape_and_blow() -> void:
	var blows: Dictionary[int, SeaSpray.Burst] = {}
	var meshes: Array[Mesh] = []
	for breed: int in WhaleBreed.ALL:
		var node: WhaleNode = auto_free(WhaleNode.new())
		add_child(node)
		node.wear(breed)
		blows[breed] = node.bursts(1.0)[0]
		meshes.append(node.multimesh.mesh)
		assert_float(node.pose(0, 16.0).origin.y).is_less(-8.0)
	assert_int(meshes.size()).is_equal(3)
	assert_object(meshes[0]).is_not_same(meshes[1])
	assert_object(meshes[1]).is_not_same(meshes[2])
	assert_float(blows[WhaleBreed.BLUE].height).is_greater(blows[WhaleBreed.HUMPBACK].height * 1.5)
	assert_float(blows[WhaleBreed.HUMPBACK].radius).is_greater(blows[WhaleBreed.BLUE].radius)
	assert_float(blows[WhaleBreed.SPERM].lean.x).is_greater(0.5)
	assert_float(blows[WhaleBreed.SPERM].place.x).is_greater(blows[WhaleBreed.HUMPBACK].place.x)


func test_it_rounds_its_back_then_lifts_its_tail_to_dive() -> void:
	var node: WhaleNode = auto_free(WhaleNode.new())
	add_child(node)
	assert_float(node.bend(0, 4.0)).is_equal(0.0)
	assert_float(node.bend(0, 9.5)).is_greater(0.0)
	assert_float(node.bend(0, 11.2)).is_less(0.0)


func test_it_comes_up_when_seen_and_dives_when_lost() -> void:
	var display: WhaleDisplay = _create_display()
	display.show_view(_simulation.view_for(1))
	var node: WhaleNode = display.node_for(_whale.id)
	assert_float(node.pose(0, node.cycle).origin.y).is_less(-8.0)
	_play(display, 10.0)
	assert_float(node.cycle).is_less(WhaleNode.DIVE_START)
	assert_float(node.pose(0, node.cycle).origin.y).is_greater(-2.0)
	_play(display, 30.0)
	assert_float(node.cycle).is_less(WhaleNode.DIVE_START)
	_whale.is_under = true
	display.show_view(_simulation.view_for(1))
	_play(display, 4.0)
	assert_object(display.node_for(_whale.id)).is_same(node)
	_play(display, 12.0)
	assert_object(display.node_for(_whale.id)).is_null()


func test_only_the_blow_shows_from_afar() -> void:
	var display: WhaleDisplay = _create_display()
	_ship.position = Vector2(220, -_state.balance.ship_vision - 20.0)
	display.show_view(_simulation.view_for(1))
	var node: WhaleNode = display.node_for(_whale.id)
	assert_int(node.multimesh.visible_instance_count).is_equal(0)
	assert_int(node._spray.material_override.render_priority).is_equal(SeaSpray.OVER_FOG)
	_ship.position = Vector2(200, 0)
	display.show_view(_simulation.view_for(1))
	assert_int(node.multimesh.visible_instance_count).is_equal(1)


func test_a_line_ties_a_harpooned_whale_to_its_hunter() -> void:
	var fleet: FleetDisplay = auto_free(FleetDisplay.new())
	add_child(fleet)
	var display: WhaleDisplay = _create_display()
	display.setup(fleet)
	_simulation.submit(1, WhalingSystem.hunt_order([_ship.id], _whale.id))
	_simulation.advance(8.0)
	fleet.show_view(_simulation.view_for(1))
	display.show_view(_simulation.view_for(1))
	_play(display, 0.5)
	assert_bool(display._lines[_whale.id].visible).is_true()
	assert_str(display._labels[_whale.id].text).contains("Harponnée").contains("%")
	assert_float(display._lines[_whale.id].basis.y.length()).is_less(_state.balance.harpoon_range + 5.0)
	_whale.hunter_id = 0
	display.show_view(_simulation.view_for(1))
	assert_dict(display._lines).is_empty()
	assert_str(display._labels[_whale.id].text).not_contains("Harponnée")


func test_a_sign_tells_the_breed_and_level_of_a_whale_in_sight() -> void:
	var display: WhaleDisplay = _create_display()
	_whale.breed = WhaleBreed.SPERM
	_whale.level = 3
	display.show_view(_simulation.view_for(1))
	assert_str(display._labels[_whale.id].text).is_equal("Cachalot\nniveau 3")
	assert_int(display.node_for(_whale.id).breed).is_equal(WhaleBreed.SPERM)
	assert_bool(display.node_for(_whale.id).is_old).is_false()
	_whale.level = 4
	display.show_view(_simulation.view_for(1))
	assert_bool(display.node_for(_whale.id).is_old).is_true()
	_ship.position = Vector2(220, -_state.balance.ship_vision - 20.0)
	display.show_view(_simulation.view_for(1))
	assert_dict(display._labels).is_empty()


func test_a_right_click_hunts_the_whale_or_unloads_the_oil() -> void:
	var camera: Camera3D = auto_free(Camera3D.new())
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 100.0
	camera.make_current()
	var input: OrderInput = auto_free(
		(load("res://game/orders/order_input.tscn") as PackedScene).instantiate()
	)
	add_child(input)
	input.setup(SeaMap.open_sea())
	var orders: Array[Order] = []
	input.order_given.connect(func(order: Order) -> void: orders.append(order))
	input.set_selected([_ship.id])
	_look_at(camera, _whale.position)
	input.show_view(_simulation.view_for(1))
	_click(input)
	assert_str(orders[0].type).is_equal(WhalingSystem.HUNT)
	assert_int(orders[0].target_id).is_equal(_whale.id)
	_ship.hold = [Goods.WHALE_OIL]
	_look_at(camera, Vector2.ZERO)
	input.show_view(_simulation.view_for(1))
	_click(input)
	assert_str(orders[1].type).is_equal(OilUnloadingSystem.UNLOAD)
	# Un galion qui en porte l'emmène en Europe : il ne la rend pas au port.
	_ship.ship_class = ShipClass.FRIGATE
	input.show_view(_simulation.view_for(1))
	_click(input)
	assert_str(orders[2].type).is_equal(MovementSystem.MOVE)


func test_the_help_line_tells_what_a_whaler_can_do() -> void:
	var help: ShipHelp = auto_free(ShipHelp.new())
	add_child(help)
	help.set_selected([_ship.id])
	help.show_view(_simulation.view_for(1))
	assert_str(help.text).contains("baleine : chasser").contains("votre port : charger")
	_ship.hold = [Goods.WHALE_OIL]
	help.show_view(_simulation.view_for(1))
	assert_str(help.text).contains("décharger l'huile")
	_ship.hold = [Goods.WHALE_OIL, Goods.FOOD]
	help.show_view(_simulation.view_for(1))
	assert_str(help.text).contains("décharger l'huile et la nourriture")


func _create_display() -> WhaleDisplay:
	var display: WhaleDisplay = auto_free(WhaleDisplay.new())
	add_child(display)
	display.set_process(false)
	return display


func _play(display: WhaleDisplay, seconds: float) -> void:
	for _step: int in int(seconds * 20.0):
		display._process(0.05)


func _look_at(camera: Camera3D, point: Vector2) -> void:
	camera.position = MapSpace.to_scene(point) + Vector3(0, 60, 0.1)
	camera.look_at(MapSpace.to_scene(point), Vector3.FORWARD)


func _click(input: OrderInput) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	click.position = get_viewport().get_visible_rect().size / 2.0
	input._unhandled_input(click)
