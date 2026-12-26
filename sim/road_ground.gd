class_name RoadGround
extends RefCounted
## Le sol autour d'un port, découpé assez fin pour y tracer des routes. Elles
## contournent la mer, les pentes, le port et les bâtiments, préfèrent le plat aux arbres
## et aux gisements, et suivent une route déjà tracée quand elle va du même côté.

const CELL: float = 1.0
## Du port au bord du terrain découpé : au-delà des bâtiments les plus lointains.
const REACH: float = 48.0
## Montée la plus raide, pour une unité de carte.
const STEEPEST: float = 0.75
## Ce que coûtent une montée, un arbre et un gisement, comparés à une case plate.
const CLIMB_COST: float = 8.0
const TREE_COST: float = 3.0
const DEPOSIT_COST: float = 6.0
## Au pied d'une falaise, sous cette hauteur, des rochers encombrent le passage.
const CLIFF_COST: float = 6.0
const CLIFF_FOOT: float = 3.5
## Ce que coûte le sol nu, comparé à une route déjà tracée.
const OFF_ROAD: float = 1.7
## Un croisement commence cette distance avant de quitter l'autre route : l'embranchement
## se détache en courbe.
const FORK: float = 3.0
## Un raccourci ne traverse que du terrain facile.
const EASY: float = 2.5 * OFF_ROAD
## Chaque tour arrondit les virages.
const ROUNDING: int = 3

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
	_grid.fill_weight_scale_region(_grid.region, OFF_ROAD)
	# La mer d'essai, sans île, n'a pas de relief.
	if map.islands.is_empty():
		return
	_survey(map, side)
	for deposit: Deposit in map.deposits_within(center, REACH):
		_weigh(deposit.position, Forest.DEPOSIT_CLEARING, DEPOSIT_COST)
	for tree: int in map.forest().near(center, REACH):
		_weigh(map.forest().position_of(tree), CELL, TREE_COST)


## Route d'un centre à l'autre, ou rien. Les deux bouts sont traversés, `others` est
## contourné : x et y, puis le rayon. `laid` contient les routes déjà tracées depuis ce
## départ : celle qui va du même côté est suivie jusqu'à un croisement.
func find_road(
	from: Vector2, to: Vector2, others: PackedVector3Array, laid: Array[PackedVector2Array] = []
) -> PackedVector2Array:
	var closed: Array[Vector2i] = []
	for other: Vector3 in others:
		for cell: Vector2i in _cells_around(Vector2(other.x, other.y), other.z):
			if not _grid.is_point_solid(cell):
				_grid.set_point_solid(cell)
				closed.append(cell)
	var trodden: Dictionary[Vector2i, float] = _tread(laid)
	var cells: Array[Vector2i] = []
	if _grid.is_in_boundsv(_cell_at(from)) and _grid.is_in_boundsv(_cell_at(to)):
		cells = _grid.get_id_path(_cell_at(from), _cell_at(to))
	var road: PackedVector2Array = []
	if not cells.is_empty():
		var last: int = cells.rfind_custom(func(cell: Vector2i) -> bool: return cell in trodden)
		var points: PackedVector2Array = [from]
		if last >= 0:
			road = _fork(laid, _center_of(cells[last]))
			points = [road[-1]]
			road = _shortened(road, FORK)
		for cell: Vector2i in cells.slice(last + 1 if last >= 0 else 1, -1):
			points.append(_center_of(cell))
		points.append(to)
		points = _straightened(points)
		if last >= 0:
			points.insert(0, road[-1])
		road = road.slice(0, -1) + _rounded(points)
	for cell: Vector2i in closed:
		_grid.set_point_solid(cell, false)
	for cell: Vector2i in trodden:
		_grid.set_point_weight_scale(cell, trodden[cell])
	return road


## Rend ces routes plus faciles que le sol nu. Renvoie ce que valaient leurs cases.
func _tread(laid: Array[PackedVector2Array]) -> Dictionary[Vector2i, float]:
	var trodden: Dictionary[Vector2i, float] = {}
	for road: PackedVector2Array in laid:
		for index: int in range(1, road.size()):
			var samples: int = ceili(road[index - 1].distance_to(road[index]) / (CELL / 2.0))
			for sample: int in samples + 1:
				var cell: Vector2i = _cell_at(
					road[index - 1].lerp(road[index], sample / maxf(samples, 1.0))
				)
				if cell not in trodden and not _grid.is_point_solid(cell):
					trodden[cell] = _grid.get_point_weight_scale(cell)
					_grid.set_point_weight_scale(cell, 1.0)
	return trodden


## La route tracée la plus proche de ce point, jusqu'à lui.
func _fork(laid: Array[PackedVector2Array], point: Vector2) -> PackedVector2Array:
	var best: PackedVector2Array = []
	var nearest: float = INF
	for road: PackedVector2Array in laid:
		for index: int in range(1, road.size()):
			var foot: Vector2 = Geometry2D.get_closest_point_to_segment(
				point, road[index - 1], road[index]
			)
			if foot.distance_to(point) < nearest - 0.01:
				nearest = foot.distance_to(point)
				best = road.slice(0, index)
				best.append(foot)
	return best


## La même route, plus courte de cette longueur, sans perdre son premier tronçon.
static func _shortened(road: PackedVector2Array, length: float) -> PackedVector2Array:
	var points: PackedVector2Array = road.duplicate()
	while points.size() > 2 and points[-1].distance_to(points[-2]) <= length:
		length -= points[-1].distance_to(points[-2])
		points.remove_at(points.size() - 1)
	points[-1] = points[-1].move_toward(points[-2], minf(length, points[-1].distance_to(points[-2]) * 0.5))
	return points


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
				var cost: float = climb * CLIMB_COST
				if lowest < CLIFF_FOOT:
					cost += Landscape.cliff(_center_of(cell)) * CLIFF_COST
				_grid.set_point_weight_scale(cell, (1.0 + cost) * OFF_ROAD)


func _weigh(center: Vector2, radius: float, cost: float) -> void:
	for cell: Vector2i in _cells_around(center, radius):
		_grid.set_point_weight_scale(cell, maxf(_grid.get_point_weight_scale(cell), (1.0 + cost) * OFF_ROAD))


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
