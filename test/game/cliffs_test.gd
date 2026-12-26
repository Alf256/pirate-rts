extends GdUnitTestSuite
## Vérifie les pans de roche dressés contre les côtes à pic.

const MAP_SEED: int = 1


func test_rock_faces_stand_on_steep_shores_and_look_at_the_sea() -> void:
	var island: Relief = _first_steep_island()
	var count: int = 0
	for tile: Rect2 in Forest.tiles(island):
		var places: Dictionary[StringName, Array] = Cliffs.places(island, tile, _random())
		for panel: StringName in Cliffs.PANELS:
			for place: Transform3D in places.get(panel, []):
				count += 1
				var foot := Vector2(place.origin.x, place.origin.z)
				var facing := Vector2(place.basis.x.x, place.basis.x.z).normalized()
				assert_float(island.height_at(foot + facing * 4.0)).is_less(
					island.height_at(foot - facing * 4.0)
				)
				# Le bas du pan est sous la mer.
				assert_float(place.origin.y).is_less(0.0)
	assert_int(count).is_greater(5)


func test_clearing_plants_never_cuts_a_cliff_but_a_road_does() -> void:
	var forest: Forest = CaribbeanMap.create().forest()
	Vegetation.load_models()
	var count: int = 0
	for grove: Forest.Grove in forest.groves:
		if Cliffs.places(grove.relief, grove.area, _random()).is_empty():
			continue
		var vegetation: Vegetation = auto_free(Vegetation.new())
		vegetation.grow(forest, grove)
		var before: int = _panels_of(vegetation)
		vegetation.clear(grove.area.get_center(), grove.area.size.length())
		assert_int(_panels_of(vegetation)).is_equal(before)
		# Mais une route ou un bâtiment s'y ouvre un passage.
		vegetation.break_cliffs(grove.area.get_center(), grove.area.size.length())
		assert_int(_panels_of(vegetation)).is_equal(0)
		count += before
		if count > 5:
			break
	assert_int(count).is_greater(5)


static func _panels_of(vegetation: Vegetation) -> int:
	var count: int = 0
	for plants: MultiMeshInstance3D in vegetation._tall_plants:
		if vegetation._tall_plants[plants] in Cliffs.PANELS:
			var shown: int = plants.multimesh.visible_instance_count
			count += plants.multimesh.instance_count if shown < 0 else shown
	return count


## Première île de la carte dont une côte est à pic.
static func _first_steep_island() -> Relief:
	var map: SeaMap = CaribbeanMap.create()
	for outline: PackedVector2Array in map.islands:
		for point: Vector2 in outline:
			if Landscape.cliff(point) > 0.9:
				return Relief.new(outline, MAP_SEED, map.bounds)
	return null


static func _random() -> RandomNumberGenerator:
	var random := RandomNumberGenerator.new()
	random.seed = MAP_SEED
	return random
