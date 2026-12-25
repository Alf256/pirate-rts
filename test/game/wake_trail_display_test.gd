extends GdUnitTestSuite


func test_each_piece_is_drawn_along_the_course_with_its_width() -> void:
	var display: WakeTrailDisplay = auto_free(
		(load("res://game/wakes/wake_trail_display.tscn") as PackedScene).instantiate()
	)
	add_child(display)
	var view := PlayerView.new()
	var narrow := WakeTrail.new()
	narrow.position = Vector2(30, 40)
	narrow.heading = PI / 2.0
	var wide := WakeTrail.new()
	wide.is_wide = true
	wide.freshness = 0.5
	view.wake_trails = [narrow, wide]
	display.show_view(view)
	var pieces: MultiMesh = display.multimesh
	assert_int(pieces.visible_instance_count).is_equal(2)
	var first: Transform3D = display.placed(narrow)
	assert_float(first.origin.x).is_equal(30.0)
	assert_float(first.origin.z).is_equal(40.0)
	# Cap vers le bas de la carte : +Y sur la carte, +Z sur la scène.
	assert_float(first.basis.x.normalized().z).is_equal_approx(1.0, 0.001)
	var second: Transform3D = display.placed(wide)
	assert_float(second.basis.z.length()).is_equal_approx(first.basis.z.length() * 2.0, 0.001)

	view.wake_trails = []
	display.show_view(view)
	assert_int(pieces.visible_instance_count).is_equal(0)
