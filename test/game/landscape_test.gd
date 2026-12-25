extends GdUnitTestSuite
## Les paysages de la carte des Caraïbes.


func test_the_islands_are_mostly_palm_groves_and_virgin_forest() -> void:
	var counts: Dictionary[int, int] = {}
	var map: SeaMap = CaribbeanMap.create()
	var total: int = 0
	for index: int in [3, 6, 9, 13]:
		var island := Relief.new(
			map.islands[index], index, ShoreMap.new(map.bounds).area
		)
		var area: Rect2 = island.area()
		for x: int in range(0, int(area.size.x), 4):
			for y: int in range(0, int(area.size.y), 4):
				var point: Vector2 = area.position + Vector2(x, y)
				var height: float = island.height_at(point)
				if height > 0.0:
					var kind: int = Landscape.kind_at(point, height, island.slope_at(point))
					counts[kind] = counts.get(kind, 0) + 1
					total += 1
	assert_array(counts.keys()).contains([
		Landscape.Kind.BEACH, Landscape.Kind.JUNGLE, Landscape.Kind.MEADOW,
		Landscape.Kind.SAVANNA, Landscape.Kind.MANGROVE, Landscape.Kind.CLIFF,
		Landscape.Kind.PALMS,
	])
	var tropical: int = counts[Landscape.Kind.PALMS] + counts[Landscape.Kind.JUNGLE]
	assert_int(tropical).is_greater((total - counts[Landscape.Kind.CLIFF]) * 3 / 4)


## Le sol lit des images, les plantes appellent les fonctions : ils doivent dire
## la même chose.
func test_the_ground_and_the_plants_agree_on_the_landscape() -> void:
	var area := Rect2(-200, -160, 400, 320)
	var image: Image = Landscape.moisture_image(area)
	for pixel: Vector2i in [Vector2i(3, 5), Vector2i(50, 40), Vector2i(97, 71)]:
		var point: Vector2 = area.position + (
			(Vector2(pixel) + Vector2(0.5, 0.5)) * Landscape.PIXEL
		)
		var read: float = 0.58 + (image.get_pixelv(pixel).r * 2.0 - 1.0) * 1.15
		assert_float(clampf(read, 0.0, 1.0)).is_equal_approx(Landscape.moisture(point), 0.02)


func test_no_cliff_stands_next_to_a_port() -> void:
	var map: SeaMap = CaribbeanMap.create()
	var ports: PackedVector2Array = map.port_sites + map.start_ports
	for index: int in [3, 6]:
		var island := Relief.new(
			map.islands[index], index, ShoreMap.new(map.bounds).area, [], [], ports
		)
		for port: Vector2 in ports:
			if island.area().has_point(port):
				for angle: int in 12:
					var point: Vector2 = port + Vector2.from_angle(TAU * angle / 12.0) * 10.0
					assert_float(island.slope_at(point)).is_less(Landscape.CLIFF_SLOPE)
