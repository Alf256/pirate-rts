extends GdUnitTestSuite
## Le capitaine : à sa place sur chaque navire, la barre en main, et le bon camp.

const STEP: float = 0.1
## Encombrement autour de lui, et hauteur au-dessus du pont, en tailles de marin.
const GIRTH: float = 0.1
const ANKLE: float = 0.3
const HAT: float = 1.12


func test_every_ship_has_a_captain_with_room_to_stand() -> void:
	for look: ShipModels.Look in ShipModels.SCENES:
		var captain: ShipCaptain = _captain_of(look)
		var model: Node3D = captain.get_parent()
		var size: float = ShipDeck.of(model).sailor_size
		var hull: TriangleMesh = null
		for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			var solid: TriangleMesh = part.mesh.generate_triangle_mesh()
			if ShipModels.HULLS.has(part.name):
				hull = solid
			if part.get_parent() != model:
				continue
			for side: int in 9:
				var aside := Vector3.ZERO if side == 8 else Vector3.RIGHT.rotated(Vector3.UP, side * PI / 4.0) * GIRTH * size
				var hit: Dictionary = solid.intersect_segment(
					captain.place() + aside + Vector3.UP * ANKLE * size,
					captain.place() + aside + Vector3.UP * HAT * size
				)
				assert_dict(hit).override_failure_message(
					"%s traverse le capitaine, navire %d" % [part.name, look]
				).is_empty()
		var deck: Dictionary = hull.intersect_ray(captain.place() + Vector3.UP * ANKLE * size, Vector3.DOWN)
		assert_float((deck["position"] as Vector3).y).is_equal_approx(captain.place().y, 0.05)


func test_no_sailor_walks_through_the_captain() -> void:
	for look: ShipModels.Look in ShipModels.SCENES:
		var captain: ShipCaptain = _captain_of(look)
		var model: Node3D = captain.get_parent()
		var crew: ShipCrew = ShipCrew.board(model, Faction.PIRATE, ShipModels.CREW[look])
		crew.set_process(false)
		for step: int in 400:
			crew.advance(STEP)
			for sailor: ShipCrew.Sailor in crew.sailors():
				if sailor.yard < 0:
					assert_float(sailor.place.distance_to(captain.place())).is_greater(
						0.2 * ShipDeck.of(model).sailor_size
					)


func test_the_helm_follows_the_turn_and_comes_back() -> void:
	for look: ShipModels.Look in ShipModels.SCENES:
		var captain: ShipCaptain = _captain_of(look)
		captain.steer(ShipCaptain.HARD_TURN)
		_wait(captain, 2.0)
		assert_float(captain.helm_angle()).is_equal_approx(1.0, 0.01)
		captain.steer(-ShipCaptain.HARD_TURN * 5.0)
		_wait(captain, 3.0)
		assert_float(captain.helm_angle()).is_equal_approx(-1.0, 0.01)
		captain.steer(0.0)
		_wait(captain, 2.0)
		assert_float(captain.helm_angle()).is_equal_approx(0.0, 0.01)
		assert_array([ShipCrew.Task.HELM, ShipCrew.Task.TILLER]).contains([captain.task()])


func test_big_ships_have_a_wheel_and_small_ones_a_tiller() -> void:
	var small: Array = ShipModels.SMALL_SHIPS.values() + [ShipModels.Look.AVISO]
	for look: ShipModels.Look in ShipModels.SCENES:
		assert_int(_captain_of(look).task()).is_equal(
			ShipCrew.Task.TILLER if look in small else ShipCrew.Task.HELM
		)


func test_a_turning_ship_turns_its_helm() -> void:
	var node: ShipNode = _ship_node()
	var ship := Ship.new()
	node.add_sample(0.0, ship)
	ship.heading = 0.6
	ship.position = Vector2(4.0, 0.0)
	node.add_sample(1.0, ship)
	for step: int in 9:
		node.show_at(step * STEP)
		node.captain().advance(STEP)
	assert_float(node.captain().helm_angle()).is_greater(0.5)


func test_he_points_at_the_target_then_takes_the_helm_again() -> void:
	var node: ShipNode = _ship_node()
	var ship := Ship.new()
	ship.heading = 0.5
	node.add_sample(0.0, ship)
	node.show_at(0.0)
	node.show_broadside(ship.larboard(), 3)
	_wait(node.captain(), 2.0)
	assert_int(node.captain().task()).is_equal(ShipCrew.Task.POINT)
	var side: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, node.captain().yaw() + MapSpace.to_yaw(ship.heading))
	assert_float(MapSpace.to_map(side).dot(ship.larboard())).is_greater(0.95)
	_wait(node.captain(), ShipCaptain.POINT_TIME)
	assert_int(node.captain().task()).is_equal(ShipCrew.Task.HELM)
	assert_float(node.captain().yaw()).is_equal_approx(0.0, 0.05)


func test_he_looks_around_when_the_ship_rests() -> void:
	var captain: ShipCaptain = _captain_of(ShipModels.Look.FRIGATE)
	captain.show_duty(ShipCrew.Duty.RESTING)
	var tasks: Dictionary[ShipCrew.Task, bool] = {}
	for step: int in roundi(ShipCaptain.REST_CYCLE / STEP):
		captain.advance(STEP)
		tasks[captain.task()] = true
	assert_dict(tasks).contains_keys([ShipCrew.Task.LOOKOUT, ShipCrew.Task.TALK])


func test_a_captured_ship_gets_a_captain_of_its_new_side() -> void:
	var node: ShipNode = _ship_node()
	var looks: Array[Mesh] = []
	for faction: int in [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE, Faction.ENGLISH]:
		node.set_look(ShipType.GALLEON, faction)
		await get_tree().process_frame
		var captains: Array[Node] = node.find_children("Captain*", "ShipCaptain", true, false)
		assert_int(captains.size()).is_equal(1)
		assert_object(captains[0]).is_same(node.captain())
		var mesh: Mesh = _drawing_of(node.captain())
		assert_array(looks).not_contains([mesh])
		looks.append(mesh)


func test_the_flagship_has_a_grander_captain_and_a_raft_has_none() -> void:
	var node: ShipNode = _ship_node()
	var ship := Ship.new()
	node.show_flagship(ship, Faction.FRENCH)
	var plain: Mesh = _drawing_of(node.captain())
	ship.is_flagship = true
	node.show_flagship(ship, Faction.FRENCH)
	assert_bool(node.captain().is_admiral()).is_true()
	assert_object(_drawing_of(node.captain())).is_not_same(plain)
	node.set_raft_look()
	assert_object(node.captain()).is_null()


func _captain_of(look: ShipModels.Look) -> ShipCaptain:
	var model: Node3D = auto_free(ShipModels.create(look, Faction.PIRATE))
	add_child(model)
	var captain: ShipCaptain = ShipCaptain.board(model, Faction.PIRATE)
	captain.set_process(false)
	return captain


func _ship_node() -> ShipNode:
	var node: ShipNode = auto_free((load("res://game/ships/ship_node.tscn") as PackedScene).instantiate())
	add_child(node)
	node.set_look(ShipType.FRIGATE, Faction.FRENCH)
	node.captain().set_process(false)
	return node


func _wait(captain: ShipCaptain, seconds: float) -> void:
	for step: int in roundi(seconds / STEP):
		captain.advance(STEP)


func _drawing_of(captain: ShipCaptain) -> Mesh:
	return (captain.get_child(0) as MultiMeshInstance3D).multimesh.mesh
