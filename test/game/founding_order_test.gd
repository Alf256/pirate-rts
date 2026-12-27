extends GdUnitTestSuite
## Clic droit sur un emplacement libre : le navire part y fonder un port, et le joueur est
## prévenu si sa cale est vide.

const PLAYER_ID: int = 1


func test_an_empty_founder_is_announced_before_it_arrives() -> void:
	var camera: Camera3D = auto_free(Camera3D.new())
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.look_at_from_position(Vector3(0.0, 100.0, 0.0), Vector3.ZERO, Vector3.FORWARD)
	camera.make_current()
	var map: SeaMap = SeaMap.open_sea()
	map.port_sites = [Vector2.ZERO]
	var simulation := Simulation.new(MatchConfig.create(
		[Faction.FRENCH], [Vector2(300, 0)], 2000, map, [Vector2(900, 0)]
	))
	var ship: Ship = simulation._state.ships[1]
	var input: OrderInput = auto_free(
		(load("res://game/orders/order_input.tscn") as PackedScene).instantiate()
	)
	input.setup(map)
	add_child(input)
	var orders: Array[Order] = []
	var advice: Array[String] = []
	input.order_given.connect(func(order: Order) -> void: orders.append(order))
	input.advised.connect(func(text: String) -> void: advice.append(text))
	for load: Array[int] in [[] as Array[int], [Goods.WOOD] as Array[int]]:
		ship.hold = load
		input.show_view(simulation.view_for(PLAYER_ID))
		input.set_selected([ship.id])
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_RIGHT
		click.pressed = true
		click.position = camera.unproject_position(Vector3.ZERO)
		input._unhandled_input(click)
	assert_array(orders.map(func(order: Order) -> StringName: return order.type)).is_equal(
		[FoundingSystem.FOUND, FoundingSystem.FOUND]
	)
	assert_int(advice.size()).is_equal(1)
	assert_str(advice[0]).contains("Cale vide")
