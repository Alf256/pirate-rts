extends GdUnitTestSuite
## Un port et ses extensions ne font qu'un ensemble, sur chaque emplacement de la carte.

const ROADS: Array[PackedVector2Array] = []
## La cale d'un chantier naval, vue de son centre : son bout, et sa pente.
const WAY_START: float = 2.6
const WAY_END: float = 9.4

var _map: SeaMap = CaribbeanMap.create()


func test_the_yard_starts_at_the_port_and_goes_around_the_extension() -> void:
	for port: Vector2 in _map.all_ports():
		for building: int in PortExtension.SIDES:
			var place: Vector2 = PortExtension.place_of(_map, port, building)
			var enclosure: PortEnclosure = _enclose(port, building)
			var sea: Vector2 = _map.seaward(port).normalized()
			for rampart: PackedVector2Array in enclosure.ramparts:
				# Au coin même du rempart du port.
				var offset: Vector2 = rampart[0] - port
				assert_float(offset.dot(sea)).is_equal_approx(-PortEnclosure.PORT_BACK, 0.01)
				assert_float(absf(offset.dot(sea.orthogonal()))).is_equal_approx(PortEnclosure.PORT_SIDE, 0.01)
				for index: int in range(1, rampart.size()):
					assert_float(place.distance_to(Geometry2D.get_closest_point_to_segment(
						place, rampart[index - 1], rampart[index]
					))).override_failure_message("port %s, %d" % [port, building]).is_greater(1.8)
			var inside: int = enclosure.courts.filter(
				func(court: PortEnclosure.Court) -> bool: return court.edge_at(place) < 0.0
			).size()
			assert_int(inside).is_equal(1)


## Le quai rejoint celui du port sans marche, puis le sol du chantier.
func test_the_quay_goes_from_the_port_to_the_shipyard() -> void:
	for port: Vector2 in _map.all_ports():
		var place: Vector2 = PortExtension.place_of(_map, port, Building.SHIPYARD)
		var enclosure: PortEnclosure = _enclose(port, Building.SHIPYARD)
		var raised: PortEnclosure.Court = enclosure.courts[0]
		var ground: float = _map.height_at(place)
		assert_float(raised.height_at(enclosure.quay[0], 0.0)).is_equal(PortEnclosure.QUAY_HEIGHT)
		assert_float(raised.height_at(enclosure.quay[1], ground)).is_equal_approx(ground, 0.01)
		assert_float(enclosure.quay[0].distance_to(enclosure.quay[1])).is_greater(2.0)
		# Un seul contour, qui ne se croise pas.
		assert_bool(Geometry2D.triangulate_polygon(raised.outline).is_empty()).is_false()


func test_a_part_of_every_shipyard_is_in_the_water() -> void:
	for port: Vector2 in _map.all_ports():
		var place: Vector2 = PortExtension.place_of(_map, port, Building.SHIPYARD)
		var front: Vector2 = _map.seaward(place).normalized()
		var wet: float = 0.0
		for step: int in 20:
			if _map.height_at(place + front * lerpf(WAY_START, WAY_END, step / 19.0)) < 0.0:
				wet += (WAY_END - WAY_START) / 20.0
		assert_float(wet).override_failure_message("port %s : %.1f" % [port, wet]).is_greater(2.0)


func test_walls_open_where_a_road_passes() -> void:
	var closed: PortWalls = _build(Building.WAREHOUSE, ROADS)
	var road: PackedVector2Array = [Vector2(-9, -20), Vector2(-9, 20)]
	var opened: PortWalls = _build(Building.WAREHOUSE, [road])
	assert_int(_count(opened, "rampart_wall")).is_less(_count(closed, "rampart_wall"))
	# Un pilier de chaque côté des deux passages.
	assert_int(_count(opened, "rampart_post")).is_equal(_count(closed, "rampart_post") + 4)


func test_walls_rise_from_the_port_with_the_works_and_grow_with_the_level() -> void:
	var walls: PortWalls = _build(Building.SHIPYARD, ROADS)
	walls.show_state(ROADS, 1, 0.5)
	var pieces: Array = walls._pieces.map(func(piece: Node3D) -> bool: return piece.visible)
	assert_int(pieces.count(true)).is_equal(ceili(pieces.size() * 0.5))
	assert_bool(pieces[0]).is_true()
	assert_bool(pieces[-1]).is_false()
	assert_int(_count(walls, "rampart_tower")).is_equal(0)
	var before: int = walls.piece_count()
	for level: int in [3, 4, 5]:
		walls.show_state(ROADS, level, 1.0)
		if level == 3:
			assert_int(_count(walls, "rampart_tower")).is_greater(0)
		else:
			assert_int(walls.piece_count()).is_greater(before)
		before = walls.piece_count()


func _enclose(port: Vector2, building: int) -> PortEnclosure:
	var place: Vector2 = PortExtension.place_of(_map, port, building)
	return PortEnclosure.create(
		building, port, _map.seaward(port).normalized(), place, _map.seaward(place).normalized()
	)


## Un port à l'origine, la mer vers +X.
func _build(building: int, roads: Array[PackedVector2Array]) -> PortWalls:
	var place: Vector2 = Vector2(0, 13) if building == Building.SHIPYARD else Vector2(-13, 0)
	var walls: PortWalls = auto_free(PortWalls.new())
	add_child(walls)
	walls.setup(
		PortEnclosure.create(building, Vector2.ZERO, Vector2.RIGHT, place, Vector2.RIGHT),
		Faction.FRENCH, func(_point: Vector2) -> float: return 1.0
	)
	walls.show_state(roads, 1, 1.0)
	return walls


func _count(walls: PortWalls, piece: String) -> int:
	return walls._pieces.filter(
		func(node: Node3D) -> bool: return node.scene_file_path.contains(piece)
	).size()
