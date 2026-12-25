extends GdUnitTestSuite
## Ce que le joueur a déjà vu de la carte.

const BOUNDS: Rect2 = Rect2(-400, -300, 800, 600)

var _exploration: Exploration


func before_test() -> void:
	_exploration = Exploration.new(BOUNDS)


func test_nothing_is_known_at_first() -> void:
	for point: Vector2 in [Vector2.ZERO, Vector2(-399, -299), Vector2(200, 100)]:
		assert_bool(_exploration.is_known(point)).is_false()


func test_a_look_reveals_what_is_in_range_only() -> void:
	_exploration.look(Vector2(50, 20), 100.0)
	assert_bool(_exploration.is_known(Vector2(50, 20))).is_true()
	assert_bool(_exploration.is_known(Vector2(140, 20))).is_true()
	assert_bool(_exploration.is_known(Vector2(50, -70))).is_true()
	assert_bool(_exploration.is_known(Vector2(162, 20))).is_false()
	assert_bool(_exploration.is_known(Vector2(50, -92))).is_false()


func test_what_was_seen_stays_known() -> void:
	_exploration.look(Vector2(-200, 0), 60.0)
	_exploration.look(Vector2(200, 0), 60.0)
	assert_bool(_exploration.is_known(Vector2(-200, 0))).is_true()
	assert_bool(_exploration.is_known(Vector2(200, 0))).is_true()
	assert_bool(_exploration.is_known(Vector2.ZERO)).is_false()


func test_looking_past_the_edge_of_the_map() -> void:
	_exploration.look(BOUNDS.end, 80.0)
	assert_bool(_exploration.is_known(BOUNDS.end - Vector2(20, 20))).is_true()
	assert_bool(_exploration.is_known(BOUNDS.end + Vector2(30, 30))).is_false()


func test_the_texture_follows_what_was_seen() -> void:
	var texture: ImageTexture = _exploration.texture()
	_exploration.look(Vector2.ZERO, 100.0)
	assert_object(_exploration.texture()).is_same(texture)
	assert_vector(Vector2(texture.get_size()) * Exploration.CELL_SIZE).is_equal(_exploration.area.size)
