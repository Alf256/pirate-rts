class_name IslandMesh
extends RefCounted
## Relief provisoire d'une île : plage, herbe puis collines, selon la distance à
## la côte. Purement visuel, seul le contour compte pour la navigation.

const CELL_SIZE: float = 5.0
const SHORE_SLOPE: float = 0.3
const HILL_START: float = 10.0
const HILL_SLOPE: float = 0.45
const MAX_HEIGHT: float = 24.0
const SEABED: float = -3.0
const SAND_HEIGHT: float = 1.6
const ROCK_HEIGHT: float = 15.0
const SAND: Color = Color("b0945c")
const GRASS: Color = Color("4f6e30")
const FOREST: Color = Color("2c4d20")
const ROCK: Color = Color("6b6354")


static func build(outline: PackedVector2Array, noise_seed: int) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = noise_seed
	noise.frequency = 0.03
	var box := Rect2(outline[0], Vector2.ZERO)
	for point: Vector2 in outline:
		box = box.expand(point)
	box = box.grow(CELL_SIZE * 2.0)
	var columns: int = ceili(box.size.x / CELL_SIZE) + 1
	var rows: int = ceili(box.size.y / CELL_SIZE) + 1
	var vertices: PackedVector3Array = []
	for row: int in rows:
		for column: int in columns:
			var point: Vector2 = box.position + Vector2(column, row) * CELL_SIZE
			vertices.append(Vector3(point.x, _height_at(point, outline, noise), point.y))

	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Une normale par face, pour un relief à facettes.
	surface.set_smooth_group(-1)
	for row: int in rows - 1:
		for column: int in columns - 1:
			var corner: int = row * columns + column
			_add_face(surface, vertices, corner, corner + 1, corner + columns)
			_add_face(surface, vertices, corner + 1, corner + columns + 1, corner + columns)
	surface.generate_normals()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = 1.0
	surface.set_material(material)
	return surface.commit()


static func _add_face(
	surface: SurfaceTool, vertices: PackedVector3Array, a: int, b: int, c: int
) -> void:
	var highest: float = maxf(vertices[a].y, maxf(vertices[b].y, vertices[c].y))
	if highest <= SEABED:
		return
	var color: Color = _color_at((vertices[a].y + vertices[b].y + vertices[c].y) / 3.0)
	for index: int in [a, b, c]:
		surface.set_color(color)
		surface.add_vertex(vertices[index])


static func _height_at(
	point: Vector2, outline: PackedVector2Array, noise: FastNoiseLite
) -> float:
	var distance: float = INF
	for index: int in outline.size():
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(
			point, outline[index], outline[(index + 1) % outline.size()]
		)
		distance = minf(distance, point.distance_to(closest))
	if not SeaMap.is_inside(point, outline):
		return maxf(-distance * SHORE_SLOPE, SEABED)
	var hills: float = maxf(distance - HILL_START, 0.0) * HILL_SLOPE
	var relief: float = 0.75 + noise.get_noise_2dv(point)
	return minf(distance * SHORE_SLOPE + hills * relief, MAX_HEIGHT * relief)


static func _color_at(height: float) -> Color:
	if height < SAND_HEIGHT:
		return SAND
	if height < ROCK_HEIGHT:
		return GRASS.lerp(FOREST, (height - SAND_HEIGHT) / (ROCK_HEIGHT - SAND_HEIGHT))
	return ROCK
