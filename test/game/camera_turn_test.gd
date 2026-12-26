extends GdUnitTestSuite
## La vue tourne autour du centre de l'écran : ce que l'on vise reste juste à tous les angles.

const YAWS: Array[float] = [0.0, 0.5, 1.6, 2.9, -2.2, -0.7]
const PLACE: Vector2 = Vector2(120, -40)

var _camera: MatchCamera


func before_test() -> void:
	_camera = auto_free((load("res://game/camera/match_camera.tscn") as PackedScene).instantiate())
	add_child(_camera)
	_camera.make_current()
	_camera.set_process(false)
	_camera.size = 60.0
	_camera.look_at_map(PLACE)


func after_test() -> void:
	_camera.get_parent().remove_child(_camera)


func test_the_screen_plane_matches_what_is_shown() -> void:
	var pixels: float = _camera.get_viewport().get_visible_rect().size.y / _camera.size
	var middle: Vector2 = _camera.unproject_position(MapSpace.to_scene(PLACE))
	for yaw: float in YAWS:
		_camera.turn_to(yaw)
		assert_vector(_camera.unproject_position(MapSpace.to_scene(PLACE))).is_equal_approx(
			middle, Vector2.ONE * 0.1
		)
		for offset: Vector2 in [Vector2(9, 0), Vector2(0, 9), Vector2(-5, 7)]:
			var shown: Vector2 = _camera.unproject_position(MapSpace.to_scene(PLACE + offset))
			assert_vector(shown - middle).is_equal_approx(
				_camera.screen_from_map() * offset * pixels, Vector2.ONE * 0.1
			)
			assert_vector(MapSpace.under_pointer(_camera, shown)).is_equal_approx(
				PLACE + offset, Vector2.ONE * 0.05
			)


func test_moving_right_goes_right_at_every_angle() -> void:
	for yaw: float in YAWS:
		_camera.look_at_map(PLACE)
		_camera.turn_to(yaw)
		_camera._pan(Vector2(10, 0))
		var right: Vector2 = MapSpace.to_map(_camera.global_basis.x).normalized()
		assert_vector(_camera.center() - PLACE).is_equal_approx(right * 10.0, Vector2.ONE * 0.05)


func test_turning_keeps_the_tilt_and_the_zoom() -> void:
	var tilt: float = _camera.global_basis.z.y
	for yaw: float in YAWS:
		_camera.turn_to(yaw)
		assert_float(_camera.global_basis.z.y).is_equal_approx(tilt, 0.001)
		assert_float(_camera.size).is_equal(60.0)


## Les motifs peints tournent autour du centre de l'écran : là, ils ne glissent pas.
func test_painted_patterns_do_not_slide_at_the_centre() -> void:
	var before: Vector2 = _pattern_at(PLACE)
	for yaw: float in YAWS:
		_camera.turn_to(yaw)
		assert_vector(_pattern_at(PLACE)).is_equal_approx(before, Vector2.ONE * 0.01)
	_camera.look_at_map(PLACE + Vector2(300, 80))
	before = _pattern_at(_camera.center())
	_camera.turn_to(1.0)
	assert_vector(_pattern_at(_camera.center())).is_equal_approx(before, Vector2.ONE * 0.01)


func test_a_new_match_starts_in_the_north() -> void:
	assert_vector(_camera.screen_from_map().x).is_equal_approx(
		MatchCamera.screen_at(0.0).x, Vector2.ONE * 0.001
	)
	assert_vector(_pattern_at(PLACE)).is_equal_approx(
		Vector2(PLACE.x - PLACE.y, PLACE.x + PLACE.y) * 0.70710678, Vector2.ONE * 0.01
	)


## Le même calcul que les shaders.
func _pattern_at(point: Vector2) -> Vector2:
	return MatchCamera._flat_axes(_camera.yaw()) * point + _camera._pattern_shift
