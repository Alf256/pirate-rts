extends GdUnitTestSuite
## Vérifie le décor : îles, eau peu profonde et végétation.

const LAND: PackedVector2Array = [
	Vector2(-80, -80), Vector2(80, -80), Vector2(80, 80), Vector2(-80, 80),
]


func test_land_rises_above_the_sea_and_sinks_away_from_the_shore() -> void:
	var island := IslandMesh.new(LAND, 1, ShoreMap.new(Rect2(-200, -200, 400, 400)))
	assert_float(island.height_at(Vector2.ZERO)).is_greater(5.0)
	assert_float(island.height_at(Vector2(70, 0))).is_greater(0.0)
	assert_float(island.height_at(Vector2(115, 0))).is_less(-1.0)


func test_shore_map_measures_the_distance_to_the_land() -> void:
	var shore := ShoreMap.new(Rect2(-200, -200, 400, 400))
	IslandMesh.new(LAND, 1, shore)
	var image: Image = shore.texture().get_image()
	assert_float(_distance(shore, image, Vector2.ZERO)).is_equal(0.0)
	assert_float(_distance(shore, image, Vector2(100, 0))).is_between(12.0, 28.0)
	assert_float(_distance(shore, image, Vector2(180, 0))).is_equal(ShoreMap.REACH)


func test_nothing_grows_in_the_sea_or_around_ports() -> void:
	var island := IslandMesh.new(LAND, 1, ShoreMap.new(Rect2(-200, -200, 400, 400)))
	var port := Vector2(80, 0)
	var vegetation: Vegetation = auto_free(Vegetation.new())
	vegetation.grow(island, {port: Vegetation.CLEARING}, 1)
	var count: int = 0
	for plants: MultiMeshInstance3D in vegetation.get_children():
		for index: int in plants.multimesh.instance_count:
			var place: Vector3 = plants.multimesh.get_instance_transform(index).origin
			count += 1
			assert_float(place.y).is_greater(-1.0)
			assert_float(Vector2(place.x, place.z).distance_to(port)).is_greater_equal(
				Vegetation.CLEARING - 0.01
			)
	assert_int(count).is_greater(100)


func _distance(shore: ShoreMap, image: Image, point: Vector2) -> float:
	var cell := Vector2i(((point - shore.area.position) / ShoreMap.CELL_SIZE).round())
	return image.get_pixelv(cell).r * ShoreMap.REACH
