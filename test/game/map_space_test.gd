extends GdUnitTestSuite
## Du pointeur au point visé sur un sol en relief.

var _camera: Camera3D


func before_test() -> void:
	_camera = auto_free(Camera3D.new())
	add_child(_camera)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = 60.0
	_camera.position = Vector3(100, 82, 100)
	_camera.look_at(Vector3.ZERO)


func test_the_pointer_finds_the_ground_whatever_its_height(
	height: float, _test_parameters := [[-4.0], [0.0], [0.4], [3.3], [17.0]]
) -> void:
	var seen: float = maxf(height, 0.0)
	var pointer: Vector2 = _camera.unproject_position(Vector3(12, seen, 5))
	var found: Vector2 = MapSpace.ground_under_pointer(
		_camera, pointer, func(_point: Vector2) -> float: return height
	)
	assert_vector(found).is_equal_approx(Vector2(12, 5), Vector2.ONE * 0.1)
