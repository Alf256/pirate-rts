extends GdUnitTestSuite
## Les îles ont de vraies montagnes, qui ne cachent rien de ce qui se joue.

## Vue de la caméra, qui regarde vers le nord-ouest.
const TOWARDS_CAMERA: Vector2 = Vector2(1.0, 1.0)
const HIGHEST_LANDMARK: float = 60.0
const STEP: float = 3.0
## Un port, une exploitation ou un soldat se voient dès cette hauteur.
const VISIBLE_TOP: float = 6.0

var _map: SeaMap


func before() -> void:
	_map = CaribbeanMap.create()


func test_the_largest_islands_have_mountains_and_every_island_has_heights() -> void:
	var mountains: int = 0
	for relief: Relief in _map.reliefs():
		var summit: float = _summit(relief)
		assert_float(summit).is_greater(Relief.MAX_HEIGHT)
		# Le pointeur cherche le sol en descendant de cette hauteur.
		assert_float(summit).is_less(MapSpace.HIGHEST_GROUND)
		mountains += int(summit > HIGHEST_LANDMARK)
	assert_int(mountains).is_greater_equal(5)


func test_mountains_never_hide_a_port_a_deposit_or_a_plain() -> void:
	var camera: MatchCamera = auto_free(
		(load("res://game/camera/match_camera.tscn") as PackedScene).instantiate()
	)
	add_child(camera)
	camera.look_at_map(Vector2.ZERO)
	var back: Vector3 = camera.global_basis.z
	var climb: float = back.y / Vector2(back.x, back.z).length()
	assert_float(Vector2(back.x, back.z).angle_to(TOWARDS_CAMERA)).is_equal_approx(0.0, 0.01)
	var places: PackedVector2Array = _map.all_ports()
	for deposit: Deposit in _map.deposits:
		places.append(deposit.position)
	for plain: Plain in _map.plains:
		places.append(plain.position)
	for place: Vector2 in places:
		var line: float = _map.height_at(place) + VISIBLE_TOP
		var hidden: float = 0.0
		for step: int in range(1, 90):
			var point: Vector2 = place + TOWARDS_CAMERA.normalized() * STEP * step
			hidden = maxf(hidden, _map.height_at(point) - line - climb * STEP * step)
		assert_float(hidden).override_failure_message(
			"%s est caché par un relief trop haut de %.1f" % [place, hidden]
		).is_equal(0.0)


func _summit(relief: Relief) -> float:
	var summit: float = 0.0
	for height: float in relief.heights():
		summit = maxf(summit, height)
	return summit
