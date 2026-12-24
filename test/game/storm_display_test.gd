extends GdUnitTestSuite


func test_storm_is_drawn_on_its_zone_then_leaves() -> void:
	var state := Match.new(Balance.new(), 1000)
	state.add_player(1, Faction.FRENCH)
	var storm := Storm.new()
	storm.id = 1
	storm.position = Vector2(300, 200)
	storm.radius = 60.0
	state.storms[1] = storm
	var display: StormDisplay = auto_free(StormDisplay.new())
	add_child(display)
	display.show_view(PlayerView.capture(state, 1))
	var node: StormNode = display.node_for(1)
	assert_float(node.position.x).is_equal(300.0)
	assert_float(node.position.z).is_equal(200.0)
	assert_float(node.mesh.get_aabb().size.x * node.scale.x).is_equal(120.0)

	storm.position = Vector2(310, 200)
	display.show_view(PlayerView.capture(state, 1))
	await await_millis(1500)
	assert_float(node.position.x).is_between(305.0, 310.1)

	state.storms.clear()
	display.show_view(PlayerView.capture(state, 1))
	assert_object(display.node_for(1)).is_null()
	await await_millis(int(StormNode.FADE_TIME * 1000.0) + 500)
	assert_int(display.get_child_count()).is_equal(0)


## Les trois couches ont leur image, et la mer s'arrête au bord exact de la zone.
func test_clouds_rain_and_sea_each_have_their_own_texture() -> void:
	var node: StormNode = await _started_storm()
	var sea: ShaderMaterial = node.mesh.surface_get_material(0)
	var clouds: ShaderMaterial = (node.get_node("Clouds") as StormClouds).material_override
	var rain: ShaderMaterial = (node.get_node("Rain") as MeshInstance3D).mesh.surface_get_material(0)
	assert_object(sea.get_shader_parameter(&"waves")).is_not_null()
	assert_object(clouds.get_shader_parameter(&"clouds")).is_not_null()
	assert_object(rain.get_shader_parameter(&"rain")).is_not_null()


## Le milieu s'ouvre : un navire s'y voit même de loin.
func test_clouds_turn_around_an_open_eye() -> void:
	var clouds: StormClouds = (await _started_storm()).get_node("Clouds")
	assert_int(clouds.multimesh.instance_count).is_greater(30)
	var first: float = clouds._puffs[0].angle
	var puff: StormClouds.Puff = clouds._puffs[0]
	clouds.turn(5.0)
	assert_float(puff.angle).is_greater(first)
	for cloud: StormClouds.Puff in clouds._puffs:
		assert_float(cloud.away).is_between(StormClouds.NEAREST, StormClouds.FARTHEST)
		assert_float(cloud.height).is_greater(ShipNode.MODEL_HEIGHT)


func test_clouds_part_in_front_of_visible_ships() -> void:
	var clouds: StormClouds = (await _started_storm()).get_node("Clouds")
	var puff: StormClouds.Puff = clouds._puffs[0]
	var hidden: Vector2 = Vector2.from_angle(puff.angle) * puff.away * 60.0
	hidden -= Vector2.ONE * puff.height
	clouds.part_over([hidden], 60.0)
	assert_float(puff.wanted_veil).is_equal_approx(StormClouds.VEIL_OVER_SHIP, 0.001)
	var closed: int = 0
	for cloud: StormClouds.Puff in clouds._puffs:
		closed += int(cloud.wanted_veil == 1.0)
	assert_int(closed).is_greater(30)
	clouds.turn(1.0)
	assert_float(puff.veil).is_equal_approx(StormClouds.VEIL_OVER_SHIP, 0.001)
	clouds.part_over([], 60.0)
	assert_float(puff.wanted_veil).is_equal(1.0)


func test_a_bolt_strikes_then_the_night_returns() -> void:
	var node: StormNode = await _started_storm()
	node.set_process(false)
	var bolt: MeshInstance3D = node.get_node("Bolt")
	node._process(StormNode.BOLT_WAIT * 2.0)
	assert_bool(bolt.visible).is_true()
	assert_float(Vector2(bolt.position.x, bolt.position.z).length()).is_less(1.0)
	node._time_to_bolt = 100.0
	node._process(StormNode.BOLT_TIME + 0.1)
	assert_bool(bolt.visible).is_false()


func _started_storm() -> StormNode:
	var node: StormNode = auto_free(StormDisplay.STORM_SCENE.instantiate())
	add_child(node)
	var storm := Storm.new()
	storm.id = 1
	storm.radius = 60.0
	node.start(storm)
	await await_idle_frame()
	return node
