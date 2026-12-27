extends GdUnitTestSuite


func test_storm_is_drawn_on_its_zone_then_leaves() -> void:
	var state := Match.new(Balance.new(), 1000)
	state.add_player(1, Faction.FRENCH)
	state.add_ship(1, Vector2(300, 200))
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


func test_storm_drawing_follows_its_size_outline_and_strength() -> void:
	var node: StormNode = await _started_storm()
	var storm := Storm.new()
	storm.radius = 30.0
	storm.strength = 0.25
	storm.lobes = Vector4(0.1, 0.0, 0.0, 0.05)
	node.show_storm(storm)
	await await_millis(int(StormNode.FADE_TIME * 1000.0) + 1500)
	assert_float(node.scale.x).is_equal_approx(30.0, 0.2)
	for part: String in [".", "Clouds", "Rain"]:
		var drawn: GeometryInstance3D = node.get_node(part)
		assert_float(drawn.get_instance_shader_parameter(&"strength") as float).is_equal_approx(0.5, 0.01)
		var lobes: Vector4 = drawn.get_instance_shader_parameter(&"lobes")
		assert_float(lobes.distance_to(storm.lobes)).is_less(0.01)


func test_each_part_of_the_storm_has_its_own_texture() -> void:
	var node: StormNode = await _started_storm()
	var sea: ShaderMaterial = node.mesh.surface_get_material(0)
	var clouds: ShaderMaterial = _clouds_of(node).material_override
	var rain: ShaderMaterial = (node.get_node("Rain") as MeshInstance3D).mesh.surface_get_material(0)
	var bolt: ShaderMaterial = (node.get_node("Bolt") as MeshInstance3D).mesh.surface_get_material(0)
	assert_object(sea.get_shader_parameter(&"waves")).is_not_null()
	assert_object(clouds.get_shader_parameter(&"banks")).is_not_null()
	assert_object(rain.get_shader_parameter(&"rain")).is_not_null()
	assert_object(bolt.get_shader_parameter(&"bolts")).is_not_null()


## Le bord des nuages est transparent : on ne voit jamais le plan qui les porte.
func test_cloud_banks_never_touch_the_edge_of_their_image() -> void:
	var banks: Image = (load("res://assets/world/storm_clouds.webp") as Texture2D).get_image()
	var last: int = banks.get_width() - 1
	for along: int in range(0, last + 1, 16):
		for point: Vector2i in [
			Vector2i(along, 0), Vector2i(along, last), Vector2i(0, along), Vector2i(last, along)
		]:
			var pixel: Color = banks.get_pixelv(point)
			assert_float(maxf(pixel.r, pixel.b)).is_less(0.02)


func test_clouds_open_over_visible_ships_then_close() -> void:
	var node: StormNode = await _started_storm()
	node.set_process(false)
	var clouds: StormClouds = _clouds_of(node)
	var material: ShaderMaterial = clouds.material_override
	node.show_ships({7: Vector2(20, 10), 8: Vector2(500, 500)})
	clouds.drift(1.0)
	var ships: PackedVector3Array = material.get_shader_parameter(&"ships")
	assert_int(material.get_shader_parameter(&"ship_count")).is_equal(1)
	assert_vector(ships[0]).is_equal(Vector3(20, 10, 1))
	assert_float(clouds.position.y).is_greater(ShipNode.MODEL_HEIGHT)

	node.show_ships({})
	clouds.drift(0.1)
	assert_int(material.get_shader_parameter(&"ship_count")).is_equal(1)
	clouds.drift(1.0)
	assert_int(material.get_shader_parameter(&"ship_count")).is_equal(0)


func test_two_storms_do_not_share_their_openings() -> void:
	var first: StormNode = await _started_storm()
	var second: StormNode = await _started_storm()
	assert_bool(_clouds_of(first).material_override == _clouds_of(second).material_override).is_false()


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


func _clouds_of(node: StormNode) -> StormClouds:
	return node.get_node("Clouds")


func _started_storm() -> StormNode:
	var node: StormNode = auto_free(StormDisplay.STORM_SCENE.instantiate())
	add_child(node)
	var storm := Storm.new()
	storm.id = 1
	storm.radius = 60.0
	node.start(storm)
	await await_idle_frame()
	return node


## Sous le voile, qui cache ce que le joueur ne voit pas, et au-dessus de la mer peinte.
func test_every_part_is_drawn_under_the_fog() -> void:
	var node: StormNode = await _started_storm()
	var fog: Node3D = auto_free((load("res://game/fog/fog_display.tscn") as PackedScene).instantiate())
	var veil: int = (fog as MeshInstance3D).material_override.render_priority
	for part: String in [".", "Clouds", "Rain", "Bolt"]:
		var drawn: MeshInstance3D = node.get_node(part)
		var material: Material = drawn.material_override
		if material == null:
			material = drawn.mesh.surface_get_material(0)
		assert_int(material.render_priority).is_between(veil - 9, veil - 1)
