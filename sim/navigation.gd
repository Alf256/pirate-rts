class_name Navigation
extends RefCounted
## Dit où un navire peut aller et par quel chemin contourner les îles.

const CELL_SIZE: float = 8.0
## Marge des cases au-delà de la zone interdite : passer d'une case libre à sa
## voisine ne coupe ainsi jamais un cap.
const CELL_MARGIN: float = CELL_SIZE * 0.75
## Écart qui garde un point rapproché de la côte du bon côté malgré les arrondis.
const NUDGE: float = 0.5
const MAX_CELL_SEARCH: int = 6

var _bounds: Rect2
## Îles élargies de la distance que les navires gardent avec la côte.
var _shores: Array[PackedVector2Array] = []
var _shore_boxes: Array[Rect2] = []
var _grid: AStarGrid2D


func _init(map: SeaMap, coast_clearance: float) -> void:
	_bounds = map.bounds
	_shores = _enlarge(map.islands, coast_clearance)
	_shore_boxes = _boxes_of(_shores)
	if not map.islands.is_empty():
		_build_grid(_enlarge(map.islands, coast_clearance + CELL_MARGIN))


func is_navigable(point: Vector2) -> bool:
	return _in_bounds(point) and not _is_inside(point, _shores, _shore_boxes)


## Vrai si un navire peut aller tout droit de `from` à `to`.
func is_clear(from: Vector2, to: Vector2) -> bool:
	if not (is_navigable(from) and is_navigable(to)):
		return false
	var box := Rect2(from, Vector2.ZERO).expand(to).grow(1.0)
	for index: int in _shores.size():
		if not _shore_boxes[index].intersects(box):
			continue
		var shore: PackedVector2Array = _shores[index]
		for corner: int in shore.size():
			var next_corner: Vector2 = shore[(corner + 1) % shore.size()]
			if Geometry2D.segment_intersects_segment(from, to, shore[corner], next_corner) != null:
				return false
	return true


## Le point lui-même, ou le plus proche en mer s'il est à terre ou hors carte.
func nearest_navigable(point: Vector2) -> Vector2:
	var inside: Vector2 = point.clamp(_bounds.position, _bounds.end)
	if is_navigable(inside):
		return inside
	var closest: Vector2 = inside
	var closest_distance: float = INF
	for shore: PackedVector2Array in _shores:
		if not SeaMap.is_inside(inside, shore):
			continue
		for corner: int in shore.size():
			var on_shore: Vector2 = Geometry2D.get_closest_point_to_segment(
				inside, shore[corner], shore[(corner + 1) % shore.size()]
			)
			var at_sea: Vector2 = on_shore + inside.direction_to(on_shore) * NUDGE
			var distance: float = inside.distance_to(at_sea)
			if distance < closest_distance and is_navigable(at_sea):
				closest = at_sea
				closest_distance = distance
	return closest if closest_distance < INF else _center_of(_closest_free_cell(inside))


## Points à rejoindre l'un après l'autre en ligne droite, sans le départ.
## Si le but est inaccessible, le chemin mène au plus près.
func find_route(from: Vector2, to: Vector2) -> Array[Vector2]:
	var goal: Vector2 = nearest_navigable(to)
	if _grid == null or is_clear(from, goal):
		return [goal]
	var goal_cell: Vector2i = _cell_reaching(goal)
	var cells: Array[Vector2i] = _grid.get_id_path(_cell_reaching(from), goal_cell, true)
	var points: Array[Vector2] = []
	for cell: Vector2i in cells:
		points.append(_center_of(cell))
	if cells.is_empty() or cells.back() == goal_cell:
		points.append(goal)
	return _straighten(from, points)


## Retire les étapes inutiles : ne garde un point que si le suivant est masqué.
func _straighten(from: Vector2, points: Array[Vector2]) -> Array[Vector2]:
	var route: Array[Vector2] = []
	var anchor: Vector2 = from
	for index: int in points.size() - 1:
		if not is_clear(anchor, points[index + 1]):
			anchor = points[index]
			route.append(anchor)
	route.append(points.back())
	return route


func _build_grid(blocked: Array[PackedVector2Array]) -> void:
	var boxes: Array[Rect2] = _boxes_of(blocked)
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(Vector2i.ZERO, Vector2i((_bounds.size / CELL_SIZE).floor()))
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for x: int in _grid.region.size.x:
		for y: int in _grid.region.size.y:
			var cell := Vector2i(x, y)
			if _is_inside(_center_of(cell), blocked, boxes):
				_grid.set_point_solid(cell)


## Case libre la plus proche que l'on rejoint tout droit depuis ce point.
func _cell_reaching(point: Vector2) -> Vector2i:
	var origin: Vector2i = _cell_at(point)
	var best := Vector2i(-1, -1)
	var best_distance: float = INF
	for x: int in range(origin.x - MAX_CELL_SEARCH, origin.x + MAX_CELL_SEARCH + 1):
		for y: int in range(origin.y - MAX_CELL_SEARCH, origin.y + MAX_CELL_SEARCH + 1):
			var cell := Vector2i(x, y)
			if not _grid.is_in_boundsv(cell) or _grid.is_point_solid(cell):
				continue
			var distance: float = point.distance_to(_center_of(cell))
			if distance < best_distance and is_clear(point, _center_of(cell)):
				best = cell
				best_distance = distance
	return best if best_distance < INF else _closest_free_cell(point)


func _closest_free_cell(point: Vector2) -> Vector2i:
	var best: Vector2i = _cell_at(point)
	var best_distance: float = INF
	for x: int in _grid.region.size.x:
		for y: int in _grid.region.size.y:
			var cell := Vector2i(x, y)
			var distance: float = point.distance_to(_center_of(cell))
			if distance < best_distance and not _grid.is_point_solid(cell):
				best = cell
				best_distance = distance
	return best


func _cell_at(point: Vector2) -> Vector2i:
	var cell := Vector2i(((point - _bounds.position) / CELL_SIZE).floor())
	return cell.clamp(Vector2i.ZERO, _grid.region.size - Vector2i.ONE)


func _center_of(cell: Vector2i) -> Vector2:
	return _bounds.position + (Vector2(cell) + Vector2(0.5, 0.5)) * CELL_SIZE


## Rect2.has_point exclut les bords est et sud, or un navire peut les atteindre.
func _in_bounds(point: Vector2) -> bool:
	return point == point.clamp(_bounds.position, _bounds.end)


static func _is_inside(
	point: Vector2, polygons: Array[PackedVector2Array], boxes: Array[Rect2]
) -> bool:
	for index: int in polygons.size():
		if boxes[index].has_point(point) and SeaMap.is_inside(point, polygons[index]):
			return true
	return false


static func _enlarge(
	polygons: Array[PackedVector2Array], distance: float
) -> Array[PackedVector2Array]:
	var enlarged: Array[PackedVector2Array] = []
	for polygon: PackedVector2Array in polygons:
		for outline: PackedVector2Array in Geometry2D.offset_polygon(polygon, distance):
			# Un contour horaire est un trou : une eau fermée, sans accès.
			if not Geometry2D.is_polygon_clockwise(outline):
				enlarged.append(outline)
	return enlarged


static func _boxes_of(polygons: Array[PackedVector2Array]) -> Array[Rect2]:
	var boxes: Array[Rect2] = []
	for polygon: PackedVector2Array in polygons:
		var box := Rect2(polygon[0], Vector2.ZERO)
		for point: Vector2 in polygon:
			box = box.expand(point)
		boxes.append(box.grow(1.0))
	return boxes
