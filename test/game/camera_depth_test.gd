extends GdUnitTestSuite
## Profondeur de la vue : serrée autour du sol affiché, pour des ombres nettes, sans
## jamais couper ce qui s'y dresse.

const CLOSE_VIEW: float = 14.0
## Ce qui vole le plus haut au-dessus du sol : un vol de perroquets.
const TALLEST: float = 22.0

var _map: SeaMap = CaribbeanMap.create()
var _camera: MatchCamera


func before_test() -> void:
	_camera = auto_free(preload("res://game/camera/match_camera.tscn").instantiate())
	add_child(_camera)
	_camera.set_process(false)
	_camera.limit_to(_map.bounds)
	_camera.show_ground(_map)


func test_the_depth_is_tight_around_a_port_seen_from_close() -> void:
	_camera.size = CLOSE_VIEW
	for port: Vector2 in _map.all_ports():
		_camera.look_at_map(port)
		assert_float(_camera.far - _camera.near).is_less(140.0)


func test_nothing_on_the_screen_is_cut(size: float, _test_parameters := [[5.0], [14.0], [40.0], [200.0]]) -> void:
	var screen: Rect2 = _camera.get_viewport().get_visible_rect()
	var random := RandomNumberGenerator.new()
	random.seed = 7
	_camera.size = size
	var seen: int = 0
	for view: int in 60:
		var center: Vector2 = _map.all_ports()[view % _map.all_ports().size()]
		_camera.turn_to(random.randf() * TAU)
		_camera.look_at_map(center + Vector2.from_angle(random.randf() * TAU) * random.randf() * 90.0)
		for index: int in 60:
			var spot: Vector2 = _camera.center() + (
				Vector2.ONE * random.randf_range(-size, size + 100.0)
				+ Vector2(1.0, -1.0) * random.randf_range(-size, size)
			).rotated(-_camera.yaw())
			var ground := MapSpace.to_scene(spot) + Vector3.UP * _map.height_at(spot)
			if not screen.has_point(_camera.unproject_position(ground)):
				continue
			seen += 1
			for point: Vector3 in [ground, ground + Vector3.UP * TALLEST]:
				var depth: float = -_camera.to_local(point).z
				if depth < _camera.near or depth > _camera.far:
					fail("%s coupé, vue de %d : %d entre %d et %d" % [point, size, depth, _camera.near, _camera.far])
					return
	assert_int(seen).is_greater(60)
