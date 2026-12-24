extends GdUnitTestSuite
## Vérifie le décor : îles, eau peu profonde et végétation.

const LAND: PackedVector2Array = [
	Vector2(-80, -80), Vector2(80, -80), Vector2(80, 80), Vector2(-80, 80),
]
const SEA: Rect2 = Rect2(-200, -200, 400, 400)


func test_land_rises_above_the_sea_and_sinks_away_from_the_shore() -> void:
	var island := IslandMesh.new(LAND, 1, SEA)
	assert_float(island.height_at(Vector2.ZERO)).is_greater(5.0)
	assert_float(island.height_at(Vector2(70, 0))).is_greater(0.0)
	assert_float(island.height_at(Vector2(115, 0))).is_less(-1.0)


func test_shore_map_measures_the_distance_to_the_land() -> void:
	var shore := ShoreMap.new(SEA)
	IslandMesh.new(LAND, 1, SEA).trace_shore(shore)
	var image: Image = shore.texture().get_image()
	assert_float(_distance(shore, image, Vector2.ZERO)).is_equal(0.0)
	assert_float(_distance(shore, image, Vector2(100, 0))).is_between(12.0, 28.0)
	assert_float(_distance(shore, image, Vector2(180, 0))).is_equal(ShoreMap.REACH)


func test_nothing_grows_in_the_sea_or_around_ports() -> void:
	var island := IslandMesh.new(LAND, 1, SEA)
	var port := Vector2(80, 0)
	var vegetation: Vegetation = _grow(island, {port: Vegetation.CLEARING})
	var count: int = 0
	for places: PackedVector2Array in vegetation._places.values():
		count += places.size()
		for place: Vector2 in places:
			assert_float(island.height_at(place)).is_greater_equal(Vegetation.LOWEST_GROUND)
			assert_float(place.distance_to(port)).is_greater_equal(Vegetation.CLEARING)
	assert_int(count).is_greater(100)


func test_from_afar_low_plants_vanish_and_trees_become_simpler() -> void:
	var vegetation: Vegetation = _grow(IslandMesh.new(LAND, 1, SEA), {})
	var near: int = _shown_triangles(vegetation)
	vegetation.show_details(false, false)
	assert_int(_shown_triangles(vegetation)).is_less(near / 2)
	vegetation.show_details(true, true)
	assert_int(_shown_triangles(vegetation)).is_equal(near)


func test_the_same_forest_grows_for_every_player() -> void:
	var first: Vegetation = _grow(IslandMesh.new(LAND, 1, SEA), {})
	var second: Vegetation = _grow(IslandMesh.new(LAND, 1, SEA), {})
	assert_int(first._places.size()).is_greater(3)
	assert_array(first._places.values()).is_equal(second._places.values())


func _grow(island: IslandMesh, clearings: Dictionary[Vector2, float]) -> Vegetation:
	Vegetation.load_models()
	var vegetation: Vegetation = auto_free(Vegetation.new())
	vegetation.grow(island, island.area(), clearings)
	return vegetation


func _shown_triangles(vegetation: Vegetation) -> int:
	var total: int = 0
	for plants: MultiMeshInstance3D in vegetation.get_children():
		if plants.visible:
			@warning_ignore("integer_division")
			total += (
				plants.multimesh.instance_count * plants.multimesh.mesh.get_faces().size() / 3
			)
	return total


func _distance(shore: ShoreMap, image: Image, point: Vector2) -> float:
	var cell := Vector2i(((point - shore.area.position) / ShoreMap.CELL_SIZE).round())
	return image.get_pixelv(cell).r * ShoreMap.REACH
