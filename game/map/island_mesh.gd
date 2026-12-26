class_name IslandMesh
extends RefCounted
## Sol d'un morceau d'île, à partir de son relief et de ce que les bâtiments ont aplani.

const STEP: float = Relief.STEP
## Plus bas, le sol est caché par la mer.
const HIDDEN_DEPTH: float = -0.8
## Un carré du relief se découpe en autant de bandes là où un bâtiment aplanit le sol.
const FINE: int = 3
## Écart des mesures qui donnent la pente du sol aplani.
const SLOPE_STEP: float = 0.5


## `cells` : carrés du relief à couvrir. Null s'ils sont tous sous la mer.
static func build(relief: Relief, cells: Rect2i, ground: LevelledGround) -> ArrayMesh:
	var heights: PackedFloat32Array = relief.heights()
	var size: Vector2i = relief.grid_size()
	var origin: Vector2 = relief.area().position
	var vertices: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var indices: PackedInt32Array = []
	# Numéro du sommet de chaque point de la grille, ou -1.
	var numbers: PackedInt32Array = []
	var width: int = cells.size.x + 1
	numbers.resize(width * (cells.size.y + 1))
	numbers.fill(-1)
	for row: int in range(cells.position.y, cells.end.y):
		for column: int in range(cells.position.x, cells.end.x):
			var corner: int = row * size.x + column
			var below: int = corner + size.x
			if (
				heights[corner] < HIDDEN_DEPTH and heights[corner + 1] < HIDDEN_DEPTH
				and heights[below] < HIDDEN_DEPTH and heights[below + 1] < HIDDEN_DEPTH
			):
				continue
			var area := Rect2(origin + Vector2(column, row) * STEP, Vector2.ONE * STEP)
			if ground.touches(area):
				_add_fine_cell(relief, ground, Vector2i(column, row), vertices, normals, indices)
				continue
			var first: int = (row - cells.position.y) * width + column - cells.position.x
			for index: int in 4:
				var place := Vector2i(column + index % 2, row + index / 2)
				var number: int = first + index % 2 + index / 2 * width
				if numbers[number] < 0:
					numbers[number] = vertices.size()
					var point: Vector2 = origin + Vector2(place) * STEP
					vertices.append(Vector3(point.x, heights[place.y * size.x + place.x], point.y))
					normals.append(_normal_at(heights, size, place.x, place.y))
			indices.append(numbers[first])
			indices.append(numbers[first + 1])
			indices.append(numbers[first + width])
			indices.append(numbers[first + 1])
			indices.append(numbers[first + width + 1])
			indices.append(numbers[first + width])
	if vertices.is_empty():
		return null
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var built := ArrayMesh.new()
	built.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return built


## Hauteur du sol dessiné en ce point : celle du triangle qui le couvre.
static func height_at(relief: Relief, ground: LevelledGround, point: Vector2) -> float:
	var origin: Vector2 = relief.area().position
	var cell := Vector2i(((point - origin) / STEP).floor())
	var size: Vector2i = relief.grid_size()
	if not Rect2i(Vector2i.ZERO, size - Vector2i.ONE).has_point(cell):
		return Relief.SEABED
	var corner: Vector2 = origin + Vector2(cell) * STEP
	if ground.touches(Rect2(corner, Vector2.ONE * STEP)):
		var fine: float = STEP / FINE
		var square: Vector2 = corner + ((point - corner) / fine).floor() * fine
		var around: Array[float] = []
		for index: int in 4:
			var place: Vector2 = square + Vector2(index % 2, index / 2) * fine
			around.append(ground.height_at(place, relief.height_at(place)))
		return triangle_height(around[0], around[1], around[2], around[3], (point - square) / fine)
	var heights: PackedFloat32Array = relief.heights()
	var first: int = cell.y * size.x + cell.x
	return triangle_height(
		heights[first], heights[first + 1], heights[first + size.x], heights[first + size.x + 1],
		(point - corner) / STEP
	)


## Hauteur dans un carré coupé en deux triangles, d'après ses quatre coins. `share` : place dans
## le carré, de 0 à 1.
static func triangle_height(
	corner: float, right: float, below: float, across: float, share: Vector2
) -> float:
	if share.x + share.y <= 1.0:
		return corner + (right - corner) * share.x + (below - corner) * share.y
	return across + (below - across) * (1.0 - share.x) + (right - across) * (1.0 - share.y)


## Un carré que touche un sol aplani, plus finement découpé. Ses bords suivent ceux des
## carrés voisins restés entiers.
static func _add_fine_cell(
	relief: Relief, ground: LevelledGround, cell: Vector2i, vertices: PackedVector3Array,
	normals: PackedVector3Array, indices: PackedInt32Array
) -> void:
	var heights: PackedFloat32Array = relief.heights()
	var size: Vector2i = relief.grid_size()
	var corner: Vector2 = relief.area().position + Vector2(cell) * STEP
	var slopes: Array[Vector3] = []
	for index: int in 4:
		slopes.append(_normal_at(heights, size, cell.x + index % 2, cell.y + index / 2))
	var first: int = vertices.size()
	for row: int in FINE + 1:
		for column: int in FINE + 1:
			var share := Vector2(column, row) / FINE
			var point: Vector2 = corner + share * STEP
			var rise: float = _rise_at(relief, ground, point)
			vertices.append(Vector3(point.x, relief.height_at(point) + rise, point.y))
			var slope: Vector3 = slopes[0].lerp(slopes[1], share.x).lerp(
				slopes[2].lerp(slopes[3], share.x), share.y
			)
			slope.x -= slope.y / SLOPE_STEP * (
				_rise_at(relief, ground, point + Vector2(SLOPE_STEP, 0.0)) - rise
			)
			slope.z -= slope.y / SLOPE_STEP * (
				_rise_at(relief, ground, point + Vector2(0.0, SLOPE_STEP)) - rise
			)
			normals.append(slope.normalized())
	for row: int in FINE:
		for column: int in FINE:
			var number: int = first + row * (FINE + 1) + column
			for step: int in [0, 1, FINE + 1, 1, FINE + 2, FINE + 1]:
				indices.append(number + step)


## Ce que les bâtiments ajoutent au relief, ou lui retirent.
static func _rise_at(relief: Relief, ground: LevelledGround, point: Vector2) -> float:
	var natural: float = relief.height_at(point)
	return ground.height_at(point, natural) - natural


static func _normal_at(
	heights: PackedFloat32Array, size: Vector2i, column: int, row: int
) -> Vector3:
	return Vector3(
		_height(heights, size, column - 1, row) - _height(heights, size, column + 1, row),
		2.0 * STEP,
		_height(heights, size, column, row - 1) - _height(heights, size, column, row + 1)
	).normalized()


static func _height(heights: PackedFloat32Array, size: Vector2i, column: int, row: int) -> float:
	return heights[
		clampi(row, 0, size.y - 1) * size.x + clampi(column, 0, size.x - 1)
	]
