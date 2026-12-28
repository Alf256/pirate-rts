class_name IslandMesh
extends RefCounted
## Sol d'un morceau d'île, à partir de son relief et de ce que les bâtiments ont aplani.

const STEP: float = Relief.STEP
## Côté d'un bloc troué, en carrés.
const BLOCK: int = 4
## Plus bas, le sol est caché par la mer.
const HIDDEN_DEPTH: float = -0.8
## Un carré du relief se découpe en autant de bandes là où un bâtiment aplanit le sol, et au
## bord de l'eau : le rivage est une courbe.
const FINE: int = 3
## Sol à découper au bord de l'eau : les vagues montent et descendent dans cette bande.
const SHORE := Vector2(-0.5, 0.6)
## Écart des mesures qui donnent la pente du sol aplani.
const SLOPE_STEP: float = 0.5
## Un carré que touche un trou se découpe bien plus fin.
const DUG_FINE: int = 9
const DUG_SLOPE_STEP: float = 0.3
## La terre remuée se voit dès ce changement de hauteur, et entièrement à celui-ci.
const BARE := Vector2(0.015, 0.11)


## `cells` : carrés du relief à couvrir, sauf ceux des blocs `without`, de `BLOCK` carrés de
## côté. Null s'ils sont tous sous la mer.
static func build(
	relief: Relief, cells: Rect2i, ground: LevelledGround, without: Dictionary[Vector2i, bool] = {}
) -> ArrayMesh:
	return mesh_of(arrays_of(relief, cells, ground, without))


static func mesh_of(arrays: Array, format: int = 0) -> ArrayMesh:
	if arrays.is_empty():
		return null
	var built := ArrayMesh.new()
	built.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, format)
	return built


## Les tableaux de `build`, ou aucun si tout est sous la mer.
static func arrays_of(
	relief: Relief, cells: Rect2i, ground: LevelledGround, without: Dictionary[Vector2i, bool] = {}
) -> Array:
	var heights: PackedFloat32Array = relief.heights()
	var size: Vector2i = relief.grid_size()
	var origin: Vector2 = relief.area().position
	var vertices: PackedVector3Array = []
	var normals: PackedVector3Array = []
	var indices: PackedInt32Array = []
	# Rouge : ce qui reste du sol d'origine. Blanc sans trou.
	var colors: PackedColorArray = []
	# Numéro du sommet de chaque point de la grille, ou -1.
	var numbers: PackedInt32Array = []
	var width: int = cells.size.x + 1
	numbers.resize(width * (cells.size.y + 1))
	numbers.fill(-1)
	for row: int in range(cells.position.y, cells.end.y):
		for column: int in range(cells.position.x, cells.end.x):
			if without.has(Vector2i(column, row) / BLOCK):
				continue
			var corner: int = row * size.x + column
			var below: int = corner + size.x
			if (
				heights[corner] < HIDDEN_DEPTH and heights[corner + 1] < HIDDEN_DEPTH
				and heights[below] < HIDDEN_DEPTH and heights[below + 1] < HIDDEN_DEPTH
			):
				continue
			var area := Rect2(origin + Vector2(column, row) * STEP, Vector2.ONE * STEP)
			if not ground.shaped.patches_in(area).is_empty():
				_whiten(colors, vertices.size())
				_add_dug_cell(relief, ground, Vector2i(column, row), vertices, normals, indices, colors)
				continue
			if ground.touches(area) or _is_shore(heights, size, Vector2i(column, row)):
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
		return []
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	if not colors.is_empty():
		_whiten(colors, vertices.size())
		arrays[Mesh.ARRAY_COLOR] = colors
	return arrays


## Hauteur du sol dessiné en ce point : celle du triangle qui le couvre, puis le trou.
static func height_at(relief: Relief, ground: LevelledGround, point: Vector2) -> float:
	return ground.with_shape(point, _whole_height_at(relief, ground, point))


static func _whole_height_at(relief: Relief, ground: LevelledGround, point: Vector2) -> float:
	var origin: Vector2 = relief.area().position
	var cell := Vector2i(((point - origin) / STEP).floor())
	var size: Vector2i = relief.grid_size()
	if not Rect2i(Vector2i.ZERO, size - Vector2i.ONE).has_point(cell):
		return Relief.SEABED
	var corner: Vector2 = origin + Vector2(cell) * STEP
	var heights: PackedFloat32Array = relief.heights()
	if ground.touches(Rect2(corner, Vector2.ONE * STEP)) or _is_shore(heights, size, cell):
		var fine: float = STEP / FINE
		var spot: Vector2i = Vector2i(((point - corner) / fine).floor()).clampi(0, FINE - 1)
		var square: Vector2 = corner + Vector2(spot) * fine
		var natural: PackedFloat32Array = _natural_heights(heights, size, cell)
		var around: Array[float] = []
		for index: int in 4:
			var place: Vector2 = square + Vector2(index % 2, index / 2) * fine
			around.append(
				natural[(spot.y + index / 2) * (FINE + 1) + spot.x + index % 2]
				+ _rise_at(relief, ground, place)
			)
		return triangle_height(around[0], around[1], around[2], around[3], (point - square) / fine)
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


## Vrai si le bord de l'eau traverse ce carré, ou le frôle.
static func _is_shore(heights: PackedFloat32Array, size: Vector2i, cell: Vector2i) -> bool:
	if cell.x < 0 or cell.y < 0 or cell.x >= size.x - 1 or cell.y >= size.y - 1:
		return false
	var corner: int = cell.y * size.x + cell.x
	var first: float = heights[corner]
	var second: float = heights[corner + 1]
	var third: float = heights[corner + size.x]
	var fourth: float = heights[corner + size.x + 1]
	return (
		(first < SHORE.y or second < SHORE.y or third < SHORE.y or fourth < SHORE.y)
		and (first > SHORE.x or second > SHORE.x or third > SHORE.x or fourth > SHORE.x)
	)


## Hauteurs avant tout chantier d'un carré finement découpé, rangée par rangée. Au bord de l'eau
## elles suivent une courbe ; le long d'un carré resté droit, elles sont droites aussi.
static func _natural_heights(
	heights: PackedFloat32Array, size: Vector2i, cell: Vector2i
) -> PackedFloat32Array:
	var points: PackedFloat32Array = []
	var last: int = FINE
	var is_curved: bool = _is_shore(heights, size, cell)
	var is_left_straight: bool = not _is_shore(heights, size, cell + Vector2i.LEFT)
	var is_right_straight: bool = not _is_shore(heights, size, cell + Vector2i.RIGHT)
	var is_top_straight: bool = not _is_shore(heights, size, cell + Vector2i.UP)
	var is_bottom_straight: bool = not _is_shore(heights, size, cell + Vector2i.DOWN)
	var around: PackedFloat32Array = []
	for row: int in range(cell.y - 1, cell.y + 3):
		for column: int in range(cell.x - 1, cell.x + 3):
			around.append(_height(heights, size, column, row))
	for row: int in FINE + 1:
		var down: float = float(row) / FINE
		var lines: PackedFloat32Array = []
		for column: int in 4:
			lines.append(cubic_interpolate(
				around[4 + column], around[8 + column], around[column], around[12 + column], down
			))
		for column: int in FINE + 1:
			var share: float = float(column) / FINE
			if (
				is_curved and not (column == 0 and is_left_straight)
				and not (column == last and is_right_straight)
				and not (row == 0 and is_top_straight) and not (row == last and is_bottom_straight)
			):
				points.append(cubic_interpolate(lines[1], lines[2], lines[0], lines[3], share))
			else:
				points.append(lerpf(
					lerpf(around[5], around[6], share), lerpf(around[9], around[10], share), down
				))
	return points


## Un carré que touche un sol aplani ou la mer, plus finement découpé. Ses bords suivent ceux des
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
	var natural: PackedFloat32Array = _natural_heights(heights, size, cell)
	var is_levelled: bool = ground.touches(Rect2(corner, Vector2.ONE * STEP))
	var first: int = vertices.size()
	for row: int in FINE + 1:
		for column: int in FINE + 1:
			var share := Vector2(column, row) / FINE
			var point: Vector2 = corner + share * STEP
			var rise: float = _rise_at(relief, ground, point) if is_levelled else 0.0
			vertices.append(Vector3(point.x, natural[row * (FINE + 1) + column] + rise, point.y))
			var slope: Vector3 = slopes[0].lerp(slopes[1], share.x).lerp(
				slopes[2].lerp(slopes[3], share.x), share.y
			)
			if is_levelled:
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


static func _whiten(colors: PackedColorArray, count: int) -> void:
	while colors.size() < count:
		colors.append(Color.WHITE)


## Un carré troué. Hors du trou il suit les triangles d'origine : aucun jour avec ses voisins.
static func _add_dug_cell(
	relief: Relief, ground: LevelledGround, cell: Vector2i, vertices: PackedVector3Array,
	normals: PackedVector3Array, indices: PackedInt32Array, colors: PackedColorArray
) -> void:
	var heights: PackedFloat32Array = relief.heights()
	var size: Vector2i = relief.grid_size()
	var corner: Vector2 = relief.area().position + Vector2(cell) * STEP
	var slopes: Array[Vector3] = []
	for index: int in 4:
		slopes.append(_normal_at(heights, size, cell.x + index % 2, cell.y + index / 2))
	var first: int = vertices.size()
	for row: int in DUG_FINE + 1:
		for column: int in DUG_FINE + 1:
			var share := Vector2(column, row) / DUG_FINE
			var point: Vector2 = corner + share * STEP
			# Au bord, la place exacte appartient au carré voisin.
			var whole: float = _whole_height_at(relief, ground, corner + share.minf(0.9999) * STEP)
			var height: float = ground.with_shape(point, whole)
			vertices.append(Vector3(point.x, height, point.y))
			var slope: Vector3 = slopes[0].lerp(slopes[1], share.x).lerp(
				slopes[2].lerp(slopes[3], share.x), share.y
			)
			var bare: float = smoothstep(BARE.x, BARE.y, absf(height - whole))
			var right := Vector2(DUG_SLOPE_STEP, 0.0)
			var down := Vector2(0.0, DUG_SLOPE_STEP)
			slope.x -= slope.y / (2.0 * DUG_SLOPE_STEP) * (
				ground.with_shape(point + right, whole) - ground.with_shape(point - right, whole)
			)
			slope.z -= slope.y / (2.0 * DUG_SLOPE_STEP) * (
				ground.with_shape(point + down, whole) - ground.with_shape(point - down, whole)
			)
			normals.append(slope.normalized())
			colors.append(Color(1.0 - bare, clampf(1.0 - (whole - height), 0.0, 1.0), 1.0))
	for row: int in DUG_FINE:
		for column: int in DUG_FINE:
			var number: int = first + row * (DUG_FINE + 1) + column
			for step: int in [0, 1, DUG_FINE + 1, 1, DUG_FINE + 2, DUG_FINE + 1]:
				indices.append(number + step)


## Ce que les bâtiments ajoutent au relief, ou lui retirent.
static func _rise_at(relief: Relief, ground: LevelledGround, point: Vector2) -> float:
	var natural: float = relief.height_at(point)
	return ground.levelled_at(point, natural) - natural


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
