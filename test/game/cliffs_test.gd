extends GdUnitTestSuite
## Vérifie la paroi des côtes à pic : continue, tournée vers la mer, et ouverte devant ce qu'on bâtit.

var _map: SeaMap = CaribbeanMap.create()


func test_the_shore_is_followed_with_the_land_on_the_same_side() -> void:
	for relief: Relief in _map.reliefs():
		for shore: PackedVector2Array in Cliffs.shores(relief):
			for index: int in range(1, shore.size() - 1):
				assert_float(shore[index].distance_to(shore[index - 1])).is_less(Cliffs.COLUMN * 1.6)
			for run: Cliffs.Run in _cliffs_of(relief)._runs:
				for column: int in run.feet.size():
					var foot: Vector2 = run.feet[column]
					var inland: Vector2 = run.inland[column] * 5.0
					assert_float(relief.height_at(foot + inland)).is_greater(relief.height_at(foot - inland))
			break


## Du pied au rebord, d'une colonne à l'autre et d'un morceau à l'autre : aucun trou, aucune pointe.
func test_the_rock_face_is_one_surface_from_the_sea_to_the_grass() -> void:
	var count: int = 0
	for relief: Relief in _map.reliefs():
		var cliffs: Cliffs = _cliffs_of(relief)
		for run: Cliffs.Run in cliffs._runs:
			assert_float(run.rise[0]).is_less(0.35)
			assert_float(run.rise[-1]).is_less(0.35)
			var last: int = Cliffs.RISERS + Cliffs.CREST
			for column: int in run.feet.size():
				if run.rise[column] < 1.0:
					continue
				count += 1
				# Le pied est sous la mer, et le bout du rebord sous l'herbe.
				assert_float(cliffs._point_at(run, column, 0).y).is_less(-1.0)
				var end: Vector3 = cliffs._point_at(run, column, last)
				assert_float(end.y).is_less(relief.height_at(MapSpace.to_map(end)))
				for row: int in last:
					var gap: float = cliffs._point_at(run, column, row).distance_to(
						cliffs._point_at(run, column, row + 1)
					)
					assert_float(gap).is_less(5.0)
	assert_int(count).is_greater(300)


func test_pieces_share_their_edges() -> void:
	for relief: Relief in _map.reliefs():
		var cliffs: Cliffs = _cliffs_of(relief)
		for index: int in range(1, cliffs._pieces.size()):
			if cliffs._spans[index].x != cliffs._spans[index - 1].x:
				continue
			assert_int(cliffs._spans[index].y - cliffs._spans[index - 1].y).is_equal(Cliffs.PIECE)
			var before: PackedVector3Array = _normals_at(cliffs, index - 1, cliffs._spans[index].y)
			assert_array(_normals_at(cliffs, index, cliffs._spans[index].y)).is_equal(before)
			return


func test_a_road_or_a_building_opens_the_cliff() -> void:
	for relief: Relief in _map.reliefs():
		var cliffs: Cliffs = _cliffs_of(relief)
		for run: Cliffs.Run in cliffs._runs:
			var column: int = run.rise.find(1.0)
			if column < 0:
				continue
			var place: Vector2 = run.feet[column]
			cliffs.open(place, 3.0)
			assert_float(run.rise[column]).is_equal(0.0)
			for row: int in Cliffs.RISERS + Cliffs.CREST + 1:
				var point: Vector3 = cliffs._point_at(run, column, row)
				assert_float(point.y).is_less(relief.height_at(MapSpace.to_map(point)))
			# Plus loin, elle reste dressée.
			for other: int in run.feet.size():
				if run.feet[other].distance_to(place) > 25.0 and run.rise[other] == 1.0:
					return
	fail("Aucune paroi ne reste dressée")


func _cliffs_of(relief: Relief) -> Cliffs:
	return auto_free(Cliffs.new(relief))


## Lumière de cette colonne, dans ce morceau.
static func _normals_at(cliffs: Cliffs, index: int, column: int) -> PackedVector3Array:
	var arrays: Array = cliffs._pieces[index].mesh.surface_get_arrays(0)
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var rows: int = Cliffs.RISERS + Cliffs.CREST + 1
	var first: int = (column - maxi(cliffs._spans[index].y - 1, 0)) * rows
	return normals.slice(first, first + rows)
