class_name IslandMesh
extends RefCounted
## Relief d'une île : plage ou falaise, plaine puis collines, selon la distance à
## la côte. Purement visuel, seul le contour compte pour la navigation.

## Écart entre deux mesures de la distance à la côte.
const CELL_SIZE: float = 4.0
## Écart entre deux points du relief, deux fois plus fin.
const STEP: float = CELL_SIZE / 2.0
const SHORE_SLOPE: float = 0.22
const SHORE_WOBBLE: float = 7.0
const HILL_START: float = 12.0
const HILL_SLOPE: float = 0.55
const MAX_HEIGHT: float = 26.0
const SEABED: float = -4.0
## Côté d'un bloc de mesures, qui ne regarde que les bords de l'île les plus proches.
const BLOCK: int = 12
## Bosses de la taille d'un arbre, pour que rien ne paraisse lisse de près.
const BUMPS: float = 0.5
const CLIFF_HEIGHT: float = 6.0
const CLIFF_WIDTH: float = 3.5
## Le plateau d'une falaise redescend jusqu'à cette distance de la côte.
const CLIFF_END: float = 45.0
## Pas de falaise si près d'un port : il lui faut une grève.
const CLIFF_FREE: float = 45.0
## Sol aplani autour d'un gisement, d'un port ou d'une plaine, puis raccordé au relief.
const TERRACE_RADIUS: float = 9.0
const PORT_RADIUS: float = 12.5
const TERRACE_EDGE: float = 8.0
const MAX_TERRACE_HEIGHT: float = 9.0
## Plus bas, le sol est caché par la mer.
const HIDDEN_DEPTH: float = -0.8

var mesh: ArrayMesh

var _ports: PackedVector2Array
var _shore_distances: PackedFloat32Array = []
var _origin: Vector2
var _columns: int
var _rows: int
var _heights: PackedFloat32Array = []


func _init(
	outline: PackedVector2Array, noise_seed: int, sea: Rect2,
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
	box = box.grow(ShoreMap.REACH).intersection(sea)
	# Même grille pour toutes les îles et pour la carte des côtes.
	_origin = sea.position + (
		((box.position - sea.position) / CELL_SIZE).floor() * CELL_SIZE
	)
	for port: Vector2 in ports:
		if box.has_point(port):
			_ports.append(port)
	var columns: int = ceili(box.size.x / CELL_SIZE) + 1
	var rows: int = ceili(box.size.y / CELL_SIZE) + 1
	_shore_distances.resize(columns * rows)
	for row: int in range(0, rows, BLOCK):
		for column: int in range(0, columns, BLOCK):
			_measure_block(
				Rect2i(column, row, BLOCK, BLOCK).intersection(Rect2i(0, 0, columns, rows)),
				columns, outline, noise
			)
	_columns = columns * 2 - 1
	_rows = rows * 2 - 1
	_raise_ground(_refine(_shore_distances, columns, rows), noise)
	for port: Vector2 in _ports:
		_level_ground(port, PORT_RADIUS)
	for terrace: Vector2 in terraces:
		_level_ground(terrace, TERRACE_RADIUS)
	for plain: Plain in plains:
		_level_ground(plain.position, plain.radius)
	mesh = _build_mesh()


## Ajoute les côtes de cette île à la carte lue par la mer.
func trace_shore(shore: ShoreMap) -> void:
	@warning_ignore("integer_division")
	var columns: int = (_columns + 1) / 2
	for index: int in _shore_distances.size():
		@warning_ignore("integer_division")
		var cell := Vector2(index % columns, index / columns)
		shore.add(_origin + cell * CELL_SIZE, _shore_distances[index])


## Hauteur du sol, entre les points de la grille.
func height_at(point: Vector2) -> float:
	var cell: Vector2 = (point - _origin) / STEP
	var column: int = floori(cell.x)
	var row: int = floori(cell.y)
	if column < 0 or row < 0 or column >= _columns - 1 or row >= _rows - 1:
		return SEABED
	var weight: Vector2 = cell - Vector2(column, row)
	var corner: int = row * _columns + column
	return lerpf(
		lerpf(_heights[corner], _heights[corner + 1], weight.x),
		lerpf(_heights[corner + _columns], _heights[corner + _columns + 1], weight.x),
		weight.y
	)


## Pente du sol : 0 à plat, 1 à 45 degrés.
func slope_at(point: Vector2) -> float:
	var cell := Vector2i(((point - _origin) / STEP).floor())
	if not Rect2i(0, 0, _columns - 1, _rows - 1).has_point(cell):
		return 0.0
	var corner: int = cell.y * _columns + cell.x
	return Vector2(
		_heights[corner + 1] - _heights[corner],
		_heights[corner + _columns] - _heights[corner]
	).length() / STEP


## Direction de la descente, mesurée assez loin pour ignorer les bosses.
func downhill_at(point: Vector2) -> Vector2:
	var across := Vector2(CELL_SIZE, 0.0)
	var along := Vector2(0.0, CELL_SIZE)
	return Vector2(
		height_at(point - across) - height_at(point + across),
		height_at(point - along) - height_at(point + along)
	).normalized()


## Faux si ce carré est entièrement sous l'eau.
func has_land(tile: Rect2) -> bool:
	var first := Vector2i(((tile.position - _origin) / STEP).floor()).maxi(0)
	var last := Vector2i(((tile.end - _origin) / STEP).ceil()).min(Vector2i(_columns, _rows) - Vector2i.ONE)
	for row: int in range(first.y, last.y + 1, 2):
		for column: int in range(first.x, last.x + 1, 2):
			if _heights[row * _columns + column] > 0.0:
				return true
	return false


func area() -> Rect2:
	return Rect2(_origin, Vector2(_columns - 1, _rows - 1) * STEP)


func _height(column: int, row: int) -> float:
	return _heights[
		clampi(row, 0, _rows - 1) * _columns + clampi(column, 0, _columns - 1)
	]


## Ajoute un point entre deux mesures, sur une courbe : la côte n'a plus d'angles.
static func _refine(
	values: PackedFloat32Array, columns: int, rows: int
) -> PackedFloat32Array:
	var wide: int = columns * 2 - 1
	var refined: PackedFloat32Array = []
	refined.resize(wide * (rows * 2 - 1))
	for row: int in rows:
		var from: int = row * columns
		var to: int = row * 2 * wide
		for column: int in columns:
			refined[to + column * 2] = values[from + column]
			if column < columns - 1:
				refined[to + column * 2 + 1] = _middle(
					values[from + maxi(column - 1, 0)], values[from + column],
					values[from + column + 1], values[from + mini(column + 2, columns - 1)]
				)
	for row: int in rows - 1:
		var line: int = row * 2 * wide
		var before: int = maxi(row - 1, 0) * 2 * wide
		var after: int = mini(row + 2, rows - 1) * 2 * wide
		for column: int in wide:
			refined[line + wide + column] = _middle(
				refined[before + column], refined[line + column],
				refined[line + 2 * wide + column], refined[after + column]
			)
	return refined


## Distance à la côte de chaque point du bloc.
func _measure_block(
	block: Rect2i, columns: int, outline: PackedVector2Array, noise: FastNoiseLite
) -> void:
	var center: Vector2 = _origin + (Vector2(block.position) + Vector2(block.size) / 2.0) * CELL_SIZE
	var reach: float = Vector2(block.size).length() * CELL_SIZE
	var edges: Array[Vector2] = []
	var nearest: float = _distance_to(center, outline)
	for index: int in outline.size():
		var from: Vector2 = outline[index]
		var to: Vector2 = outline[(index + 1) % outline.size()]
		if center.distance_to(
			Geometry2D.get_closest_point_to_segment(center, from, to)
		) <= nearest + reach:
			edges.append(from)
			edges.append(to)
	for row: int in range(block.position.y, block.end.y):
		for column: int in range(block.position.x, block.end.x):
			var point: Vector2 = _origin + Vector2(column, row) * CELL_SIZE
			var squared: float = INF
			for index: int in range(0, edges.size(), 2):
				squared = minf(squared, point.distance_squared_to(
					Geometry2D.get_closest_point_to_segment(point, edges[index], edges[index + 1])
				))
			# Positive en mer, négative sur terre.
			var distance: float = sqrt(squared) * (-1.0 if SeaMap.is_inside(point, outline) else 1.0)
			# Des criques et des pointes, sans s'écarter vraiment du contour.
			_shore_distances[row * columns + column] = distance + (
				noise.get_noise_2dv(point * 2.3) * SHORE_WOBBLE
			)


static func _middle(before: float, from: float, to: float, after: float) -> float:
	return (9.0 * (from + to) - before - after) / 16.0


func _raise_ground(distances: PackedFloat32Array, noise: FastNoiseLite) -> void:
	_heights.resize(distances.size())
	for row: int in _rows:
		for column: int in _columns:
			var index: int = row * _columns + column
			var distance: float = distances[index]
			if distance > CLIFF_WIDTH:
				_heights[index] = maxf(-distance * SHORE_SLOPE, SEABED)
				continue
			var point: Vector2 = _origin + Vector2(column, row) * STEP
			var height: float = _height_for(distance, noise.get_noise_2dv(point))
			if distance > -CLIFF_END:
				height += _cliff_at(point, distance)
			height += noise.get_noise_2dv(point * 7.0) * BUMPS * minf(-distance / 6.0, 1.0)
			_heights[index] = height


## Hauteur ajoutée à la plage par une falaise.
func _cliff_at(point: Vector2, distance: float) -> float:
	var cliff: float = Landscape.cliff(point)
	if cliff == 0.0:
		return 0.0
	for port: Vector2 in _ports:
		cliff *= smoothstep(CLIFF_FREE * 0.6, CLIFF_FREE, port.distance_to(point))
	var rise: float = smoothstep(0.5, -CLIFF_WIDTH, distance)
	# Le plateau redescend doucement vers l'intérieur.
	return cliff * CLIFF_HEIGHT * rise * smoothstep(-CLIFF_END, -12.0, distance)


func _level_ground(center: Vector2, radius: float) -> void:
	var level: float = clampf(height_at(center), 1.0, MAX_TERRACE_HEIGHT)
	var reach: float = radius + TERRACE_EDGE
	var first := Vector2i(((center - _origin - Vector2.ONE * reach) / STEP).floor())
	var last := Vector2i(((center - _origin + Vector2.ONE * reach) / STEP).ceil())
	for row: int in range(maxi(first.y, 0), mini(last.y, _rows - 1) + 1):
		for column: int in range(maxi(first.x, 0), mini(last.x, _columns - 1) + 1):
			var point: Vector2 = _origin + Vector2(column, row) * STEP
			var index: int = row * _columns + column
			# La plage garde sa pente jusqu'à l'eau.
			_heights[index] = lerpf(
				_heights[index], level,
				smoothstep(0.0, 0.9, _heights[index])
				* smoothstep(reach, radius, point.distance_to(center))
			)


func _build_mesh() -> ArrayMesh:
	var vertices: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var indices: PackedInt32Array = []
	# Numéro du sommet de chaque point de la grille, ou -1.
	var numbers: PackedInt32Array = []
	numbers.resize(_heights.size())
	numbers.fill(-1)
	for row: int in _rows - 1:
		for column: int in _columns - 1:
			var corner: int = row * _columns + column
			var below: int = corner + _columns
			if (
				_heights[corner] < HIDDEN_DEPTH and _heights[corner + 1] < HIDDEN_DEPTH
				and _heights[below] < HIDDEN_DEPTH and _heights[below + 1] < HIDDEN_DEPTH
			):
				continue
			for index: int in [corner, corner + 1, below, below + 1]:
				if numbers[index] < 0:
					numbers[index] = vertices.size()
					var place := Vector2i(
						column + (index - corner) % _columns, row + int(index >= below)
					)
					var point: Vector2 = _origin + Vector2(place) * STEP
					vertices.append(Vector3(point.x, _heights[index], point.y))
					normals.append(_normal_at(place.x, place.y))
			indices.append(numbers[corner])
			indices.append(numbers[corner + 1])
			indices.append(numbers[below])
			indices.append(numbers[corner + 1])
			indices.append(numbers[below + 1])
			indices.append(numbers[below])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var built := ArrayMesh.new()
	built.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return built


func _normal_at(column: int, row: int) -> Vector3:
	return Vector3(
		_height(column - 1, row) - _height(column + 1, row),
		2.0 * STEP,
		_height(column, row - 1) - _height(column, row + 1)
	).normalized()


static func _distance_to(point: Vector2, outline: PackedVector2Array) -> float:
	var nearest: float = INF
	for index: int in outline.size():
		nearest = minf(nearest, point.distance_to(Geometry2D.get_closest_point_to_segment(
			point, outline[index], outline[(index + 1) % outline.size()]
		)))
	return nearest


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
