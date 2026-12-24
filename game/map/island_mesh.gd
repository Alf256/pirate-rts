class_name IslandMesh
extends RefCounted
## Relief d'une île : plage, plaine puis collines, selon la distance à la côte.
## Purement visuel, seul le contour compte pour la navigation.

const CELL_SIZE: float = 4.0
const SHORE_SLOPE: float = 0.22
const SHORE_WOBBLE: float = 7.0
const HILL_START: float = 12.0
const HILL_SLOPE: float = 0.55
const MAX_HEIGHT: float = 26.0
const SEABED: float = -4.0
## Sol aplani autour d'un gisement, d'un port ou d'une plaine, puis raccordé au relief.
const TERRACE_RADIUS: float = 9.0
const TERRACE_EDGE: float = 8.0
const MAX_TERRACE_HEIGHT: float = 9.0
const MATERIAL: ShaderMaterial = preload("res://game/map/island.tres")

var mesh: ArrayMesh

var _origin: Vector2
var _columns: int
var _rows: int
var _heights: PackedFloat32Array = []


func _init(
	outline: PackedVector2Array, noise_seed: int, shore: ShoreMap,
	terraces: PackedVector2Array = [], plains: Array[Plain] = [],
	ports: PackedVector2Array = []
) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = noise_seed
	noise.frequency = 0.03
	var box := Rect2(outline[0], Vector2.ZERO)
	for point: Vector2 in outline:
		box = box.expand(point)
	# Rien n'est visible hors de la mer représentée.
	box = box.grow(ShoreMap.REACH).intersection(shore.area)
	# Même grille pour toutes les îles et pour la carte des côtes.
	_origin = shore.area.position + (
		((box.position - shore.area.position) / CELL_SIZE).floor() * CELL_SIZE
	)
	_columns = ceili(box.size.x / CELL_SIZE) + 1
	_rows = ceili(box.size.y / CELL_SIZE) + 1
	for row: int in _rows:
		for column: int in _columns:
			var point: Vector2 = _origin + Vector2(column, row) * CELL_SIZE
			var roughness: float = noise.get_noise_2dv(point)
			# Des criques et des pointes, sans s'écarter vraiment du contour.
			var distance: float = _distance_to_shore(point, outline) + (
				noise.get_noise_2dv(point * 2.3) * SHORE_WOBBLE
			)
			shore.add(point, distance)
			_heights.append(_height_for(distance, roughness))
	for port: Vector2 in ports:
		_level_ground(port, Town.MAX_RADIUS)
	for terrace: Vector2 in terraces:
		_level_ground(terrace, TERRACE_RADIUS)
	for plain: Plain in plains:
		_level_ground(plain.position, plain.radius)
	mesh = _build_mesh()


## Hauteur du sol, entre les points de la grille.
func height_at(point: Vector2) -> float:
	var cell: Vector2 = (point - _origin) / CELL_SIZE
	var column: int = floori(cell.x)
	var row: int = floori(cell.y)
	if column < 0 or row < 0 or column >= _columns - 1 or row >= _rows - 1:
		return SEABED
	var weight: Vector2 = cell - Vector2(column, row)
	return lerpf(
		lerpf(_height(column, row), _height(column + 1, row), weight.x),
		lerpf(_height(column, row + 1), _height(column + 1, row + 1), weight.x),
		weight.y
	)


func area() -> Rect2:
	return Rect2(_origin, Vector2(_columns - 1, _rows - 1) * CELL_SIZE)


func _height(column: int, row: int) -> float:
	return _heights[
		clampi(row, 0, _rows - 1) * _columns + clampi(column, 0, _columns - 1)
	]


func _level_ground(center: Vector2, radius: float) -> void:
	var level: float = clampf(height_at(center), 1.0, MAX_TERRACE_HEIGHT)
	var reach: float = radius + TERRACE_EDGE
	var first := Vector2i(((center - _origin - Vector2.ONE * reach) / CELL_SIZE).floor())
	var last := Vector2i(((center - _origin + Vector2.ONE * reach) / CELL_SIZE).ceil())
	for row: int in range(maxi(first.y, 0), mini(last.y, _rows - 1) + 1):
		for column: int in range(maxi(first.x, 0), mini(last.x, _columns - 1) + 1):
			var point: Vector2 = _origin + Vector2(column, row) * CELL_SIZE
			var index: int = row * _columns + column
			# La plage garde sa pente jusqu'à l'eau.
			if _heights[index] > 0.0:
				_heights[index] = lerpf(
					level, _heights[index],
					smoothstep(radius, reach, point.distance_to(center))
				)


func _build_mesh() -> ArrayMesh:
	var vertices: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var indices: PackedInt32Array = []
	for row: int in _rows:
		for column: int in _columns:
			var point: Vector2 = _origin + Vector2(column, row) * CELL_SIZE
			vertices.append(Vector3(point.x, _height(column, row), point.y))
			normals.append(Vector3(
				_height(column - 1, row) - _height(column + 1, row),
				2.0 * CELL_SIZE,
				_height(column, row - 1) - _height(column, row + 1)
			).normalized())
	for row: int in _rows - 1:
		for column: int in _columns - 1:
			var corner: int = row * _columns + column
			var square: Array[int] = [corner, corner + 1, corner + _columns, corner + _columns + 1]
			if square.any(func(index: int) -> bool: return _heights[index] > SEABED):
				indices.append_array([
					square[0], square[1], square[2], square[1], square[3], square[2],
				])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var built := ArrayMesh.new()
	built.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	built.surface_set_material(0, MATERIAL)
	return built


## Positive en mer, négative sur terre.
static func _distance_to_shore(point: Vector2, outline: PackedVector2Array) -> float:
	var nearest: float = INF
	for index: int in outline.size():
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(
			point, outline[index], outline[(index + 1) % outline.size()]
		)
		nearest = minf(nearest, point.distance_squared_to(closest))
	return sqrt(nearest) * (-1.0 if SeaMap.is_inside(point, outline) else 1.0)


static func _height_for(distance: float, noise: float) -> float:
	if distance >= 0.0:
		return maxf(-distance * SHORE_SLOPE, SEABED)
	var inland: float = -distance
	var relief: float = 0.75 + noise
	var hills: float = maxf(inland - HILL_START, 0.0) * HILL_SLOPE * relief
	# Le sommet s'arrondit au lieu d'être coupé net.
	return inland * SHORE_SLOPE * (1.0 if inland < HILL_START else HILL_START / inland) + (
		MAX_HEIGHT * relief * (1.0 - exp(-hills / (MAX_HEIGHT * relief)))
	)
