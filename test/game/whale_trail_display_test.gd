extends GdUnitTestSuite


func test_each_breed_draws_its_own_marks() -> void:
	var display: WhaleTrailDisplay = auto_free(
		(load("res://game/wakes/whale_trail_display.tscn") as PackedScene).instantiate()
	)
	add_child(display)
	var view := PlayerView.new()
	for breed: int in WhaleBreed.ALL:
		for is_blow: bool in [false, true]:
			view.whale_trails.append(_mark(breed, is_blow))
	display.show_view(view)
	assert_int(display.multimesh.visible_instance_count).is_equal(6)
	var sizes: Array[Vector2] = []
	for trail: WhaleTrail in view.whale_trails:
		var basis: Basis = display.placed(trail).basis
		var size := Vector2(basis.x.length(), basis.z.length())
		assert_array(sizes).not_contains([size])
		sizes.append(size)
		# Un rond est rond.
		if not trail.is_blow:
			assert_float(size.x).is_equal_approx(size.y, 0.001)
	view.whale_trails = []
	display.show_view(view)
	assert_int(display.multimesh.visible_instance_count).is_equal(0)


## Cap vers +X : devant, donc +X, et à gauche, donc -Z sur la scène.
func test_a_sperm_whale_blows_ahead_to_its_left() -> void:
	var display: WhaleTrailDisplay = auto_free(
		(load("res://game/wakes/whale_trail_display.tscn") as PackedScene).instantiate()
	)
	add_child(display)
	var place: Vector3 = display.placed(_mark(WhaleBreed.SPERM, true)).origin
	assert_float(place.x).is_greater(1.0)
	assert_float(place.z).is_less(-0.5)
	assert_float(display.placed(_mark(WhaleBreed.BLUE, true)).origin.x).is_equal(0.0)


func _mark(breed: int, is_blow: bool) -> WhaleTrail:
	var trail := WhaleTrail.new()
	trail.breed = breed
	trail.is_blow = is_blow
	return trail
