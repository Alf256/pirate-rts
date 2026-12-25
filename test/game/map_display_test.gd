extends GdUnitTestSuite
## Vérifie le décor : îles, eau peu profonde et végétation.

const LAND: PackedVector2Array = [
	Vector2(-80, -80), Vector2(80, -80), Vector2(80, 80), Vector2(-80, 80),
]
const SEA: Rect2 = Rect2(-200, -200, 400, 400)


func test_land_rises_above_the_sea_and_sinks_away_from_the_shore() -> void:
	var island := Relief.new(LAND, 1, SEA)
	assert_float(island.height_at(Vector2.ZERO)).is_greater(5.0)
	assert_float(island.height_at(Vector2(70, 0))).is_greater(0.0)
	assert_float(island.height_at(Vector2(115, 0))).is_less(-1.0)


func test_shore_map_measures_the_distance_to_the_land() -> void:
	var shore := ShoreMap.new(SEA)
	shore.add_island(Relief.new(LAND, 1, SEA))
	var image: Image = shore.texture().get_image()
	assert_float(_distance(shore, image, Vector2.ZERO)).is_equal(0.0)
	assert_float(_distance(shore, image, Vector2(100, 0))).is_between(12.0, 28.0)
	assert_float(_distance(shore, image, Vector2(180, 0))).is_equal(ShoreMap.REACH)


func test_nothing_grows_in_the_sea_or_around_ports() -> void:
	var port := Vector2(80, 0)
	var map: SeaMap = _map_with([port])
	var places: PackedVector2Array = []
	for vegetation: Vegetation in _grow(map):
		for plants: PackedVector2Array in vegetation._places.values():
			places.append_array(plants)
		for tree: int in _standing(vegetation):
			places.append(map.forest().position_of(tree))
	assert_int(places.size()).is_greater(100)
	for place: Vector2 in places:
		assert_float(map.height_at(place)).is_greater_equal(Forest.LOWEST_GROUND)
		assert_float(place.distance_to(port)).is_greater_equal(Forest.PORT_CLEARING)


func test_a_felled_tree_disappears_and_the_others_stay() -> void:
	var map: SeaMap = _map_with([])
	var grown: Array[Vegetation] = _grow(map)
	# Le carré le plus boisé.
	grown.sort_custom(func(a: Vegetation, b: Vegetation) -> bool:
		return _standing(a).size() > _standing(b).size()
	)
	var vegetation: Vegetation = grown[0]
	var trees: Array[int] = _standing(vegetation)
	assert_int(trees.size()).is_greater(10)
	for tree: int in [trees[0], trees[10], trees[-1]]:
		assert_bool(vegetation.fell(tree, false)).is_true()
		assert_bool(vegetation.fell(tree, false)).is_false()
		trees.erase(tree)
	assert_array(_standing(vegetation)).contains_exactly_in_any_order(trees)
	for plants: MultiMeshInstance3D in vegetation._trees:
		var ranks: PackedInt32Array = vegetation._trees[plants]
		if ranks.size() < plants.multimesh.instance_count:
			assert_int(plants.multimesh.visible_instance_count).is_equal(ranks.size())


func test_a_felled_tree_grows_back_in_three_sizes_at_its_place() -> void:
	var map: SeaMap = _map_with([])
	var vegetation: Vegetation = _grow(map)[0]
	var before: Array[int] = _standing(vegetation)
	var tree: int = before[5]
	vegetation.fell(tree, false)
	for size: float in [0.2, 0.5, 1.0]:
		var place: Transform3D = map.forest().place_of(tree).scaled_local(Vector3.ONE * size)
		assert_bool(vegetation.grow_back(tree, place)).is_true()
		assert_array(_standing(vegetation)).contains_exactly_in_any_order(before)
		for plants: MultiMeshInstance3D in vegetation._trees:
			var index: int = vegetation._trees[plants].find(tree)
			if index >= 0:
				assert_int(plants.multimesh.visible_instance_count).is_equal(
					plants.multimesh.instance_count
				)
	assert_bool(vegetation.grow_back(map.forest().size(), Transform3D.IDENTITY)).is_false()


func test_passing_settlers_push_plants_aside_but_never_a_tree() -> void:
	var vegetation: Vegetation = _grow(_map_with([]))[0]
	var trees: Array[int] = _standing(vegetation)
	vegetation.clear(vegetation._tile.get_center(), vegetation._tile.size.length())
	for plants: PackedVector2Array in vegetation._places.values():
		assert_int(plants.size()).is_equal(0)
	assert_array(_standing(vegetation)).is_equal(trees)


func test_from_afar_low_plants_vanish_and_trees_become_simpler() -> void:
	var vegetation: Vegetation = _grow(_map_with([]))[0]
	var near: int = _shown_triangles(vegetation)
	vegetation.show_details(false, false)
	assert_int(_shown_triangles(vegetation)).is_less(near / 2)
	vegetation.show_details(true, true)
	assert_int(_shown_triangles(vegetation)).is_equal(near)


func _map_with(ports: Array[Vector2]) -> SeaMap:
	var map := SeaMap.new()
	map.bounds = SEA
	map.islands = [LAND]
	map.start_ports = ports
	return map


func _grow(map: SeaMap) -> Array[Vegetation]:
	Vegetation.load_models()
	var grown: Array[Vegetation] = []
	for grove: Forest.Grove in map.forest().groves:
		grown.append(auto_free(Vegetation.new()))
		grown[-1].grow(map.forest(), grove)
	return grown


## Rang des arbres encore debout.
func _standing(vegetation: Vegetation) -> Array[int]:
	var trees: Array[int] = []
	for ranks: PackedInt32Array in vegetation._trees.values():
		trees.append_array(Array(ranks))
	return trees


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
