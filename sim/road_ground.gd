class_name RoadGround
extends RefCounted
## Le sol autour d'un port, découpé assez fin pour y tracer des routes. Elles
## contournent la mer, les pentes, le port et les bâtiments, et préfèrent le plat aux
## arbres et aux gisements.

const CELL: float = 1.0
## Du port au bord du terrain découpé : au-delà des bâtiments les plus lointains.
const REACH: float = 48.0
## Montée la plus raide, pour une unité de carte.
const STEEPEST: float = 0.75
## Ce que coûtent une montée, un arbre et un gisement, comparés à une case plate.
const CLIMB_COST: float = 8.0
const TREE_COST: float = 3.0
const DEPOSIT_COST: float = 6.0
## Un raccourci ne traverse que du terrain facile.
const EASY: float = 2.5
## Chaque tour arrondit les virages.
const ROUNDING: int = 2

var _grid := AStarGrid2D.new()
var _origin: Vector2


func _init(map: SeaMap, center: Vector2) -> void:
	_origin = center - Vector2.ONE * REACH
	var side: int = ceili(REACH * 2.0 / CELL)
	_grid.region = Rect2i(0, 0, side, side)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()
	# La mer d'essai, sans île, n'a pas de relief.
	if map.islands.is_empty():
		return
	_survey(map, side)
	for deposit: Deposit in map.deposits_within(center, REACH):
		_weigh(deposit.position, Forest.DEPOSIT_CLEARING, DEPOSIT_COST)
	for tree: int in map.forest().near(center, REACH):
		_weigh(map.forest().position_of(tree), CELL, TREE_COST)


## Route d'un centre à l'autre, ou rien. Les deux bouts sont traversés, `others` est
## contourné : x et y, puis le rayon.
func find_road(from: Vector2, to: Vector2, others: PackedVector3Array) -> PackedVector2Array:
	var closed: Array[Vector2i] = []
	for other: Vector3 in others:
		for cell: Vector2i in _cells_around(Vector2(other.x, other.y), other.z):
			if not _grid.is_point_solid(cell):
				_grid.set_point_solid(cell)
				closed.append(cell)
	var cells: Array[Vector2i] = []
	if _grid.is_in_boundsv(_cell_at(from)) and _grid.is_in_boundsv(_cell_at(to)):
		cells = _grid.get_id_path(_cell_at(from), _cell_at(to))
	var road: PackedVector2Array = []
	if not cells.is_empty():
		var points: PackedVector2Array = [from]
		for cell: Vector2i in cells.slice(1, -1):
			points.append(_center_of(cell))
		points.append(to)
		road = _rounded(_straightened(points))
	for cell: Vector2i in closed:
		_grid.set_point_solid(cell, false)
	return road


func _survey(map: SeaMap, side: int) -> void:
	var heights: PackedFloat32Array = []
	for row: int in side + 1:
		for column: int in side + 1:
			heights.append(map.height_at(_origin + Vector2(column, row) * CELL))
	for row: int in side:
		for column: int in side:
			var corner: int = row * (side + 1) + column
			var corners: Array[float] = [
				heights[corner], heights[corner + 1],
				heights[corner + side + 1], heights[corner + side + 2],
			]
			var lowest: float = corners.min()
			var climb: float = Vector2(
				corners[1] + corners[3] - corners[0] - corners[2],
				corners[2] + corners[3] - corners[0] - corners[1]
			).length() / (2.0 * CELL)
			var cell := Vector2i(column, row)
			if lowest < LandNavigation.LOWEST_GROUND or climb > STEEPEST:
				_grid.set_point_solid(cell)
			else:
				_grid.set_point_weight_scale(cell, 1.0 + climb * CLIMB_COST)


func _weigh(center: Vector2, radius: float, cost: float) -> void:
	for cell: Vector2i in _cells_around(center, radius):
		_grid.set_point_weight_scale(cell, maxf(_grid.get_point_weight_scale(cell), 1.0 + cost))


func _cells_around(center: Vector2, radius: float) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var first: Vector2i = _cell_at(center - Vector2.ONE * radius)
	var last: Vector2i = _cell_at(center + Vector2.ONE * radius)
	for x: int in range(first.x, last.x + 1):
		for y: int in range(first.y, last.y + 1):
			var cell := Vector2i(x, y)
			if _grid.is_in_boundsv(cell) and _center_of(cell).distance_to(center) <= radius:
				found.append(cell)
	return found


## Retire les étapes inutiles : ne garde un point que si le suivant est masqué.
func _straightened(points: PackedVector2Array) -> PackedVector2Array:
	var road: PackedVector2Array = [points[0]]
	for index: int in range(1, points.size() - 1):
		if not _is_easy(road[-1], points[index + 1]):
			road.append(points[index])
	road.append(points[-1])
	return road


func _is_easy(from: Vector2, to: Vector2) -> bool:
	var samples: int = maxi(ceili(from.distance_to(to) / (CELL / 3.0)), 1)
	for index: int in samples + 1:
		var cell: Vector2i = _cell_at(from.lerp(to, float(index) / samples))
		if _grid.is_point_solid(cell) or _grid.get_point_weight_scale(cell) > EASY:
			return false
	return true


## Coupe chaque virage au quart, comme un sentier tassé par les pas.
static func _rounded(points: PackedVector2Array) -> PackedVector2Array:
	for _round: int in ROUNDING:
		var road: PackedVector2Array = [points[0]]
		for index: int in range(1, points.size() - 1):
			road.append(points[index].lerp(points[index - 1], 0.25))
			road.append(points[index].lerp(points[index + 1], 0.25))
		road.append(points[-1])
		points = road
	return points


func _cell_at(point: Vector2) -> Vector2i:
	return Vector2i(((point - _origin) / CELL).floor())


func _center_of(cell: Vector2i) -> Vector2:
	return _origin + (Vector2(cell) + Vector2(0.5, 0.5)) * CELL
