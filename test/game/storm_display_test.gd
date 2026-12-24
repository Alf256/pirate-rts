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
