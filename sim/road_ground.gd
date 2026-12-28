class_name RoadGround
extends RefCounted
## Le sol autour d'un port, découpé assez fin pour y tracer des routes. Elles
## contournent la mer, les pentes, le port et les bâtiments, préfèrent le plat aux arbres
## et aux gisements, et suivent une route déjà tracée quand elle va du même côté.

const CELL: float = 1.0
## Du port au bord du terrain découpé, puis d'un gisement de ce port au même bord : la place
## d'un détour.
const TOWN_REACH: float = 48.0
const DEPOSIT_REACH: float = 18.0
## Le bord du terrain est au moins aussi loin de ce qu'une route rejoint.
const MARGIN: float = 8.0
## Une route arrive de face : ces derniers pas sont droits.
const THRESHOLD: float = 2.0
## Du milieu d'une route à ce qui la borde.
const VERGE: float = 0.7
## Montée la plus raide, pour une unité de carte.
const STEEPEST: float = 0.75
## Ce que coûtent une montée, un arbre et un gisement, comparés à une case plate.
const CLIMB_COST: float = 8.0
const TREE_COST: float = 3.0
const DEPOSIT_COST: float = 6.0
## Au pied d'une falaise, sous cette hauteur, des rochers encombrent le passage.
const CLIFF_COST: float = 6.0
## La place gardée pour agrandir un port, et un domaine clos : une route n'y passe que s'il n'y a rien d'autre.
const RESERVE_COST: float = 60.0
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
## Un virage coupé de plus loin passerait dans le mur qu'il contourne.
const LONGEST_CUT: float = 1.5
## Un point aussi près du trait de ses voisins ne sert à rien.
const STRAIGHT: float = 0.01

var _grid := AStarGrid2D.new()
var _area: Rect2
## Cases fermées par des murs, pas par le terrain.
var _closed: Array[Vector2i] = []
## Ce que valaient les cases des domaines avant `avoid`.
var _avoided: Dictionary[Vector2i, float] = {}


## `ends` : ce que des routes peuvent rejoindre hors de la ville, comme un gisement.
func _init(map: SeaMap, center: Vector2, ends: PackedVector2Array) -> void:
	_area = Rect2(center, Vector2.ZERO).grow(TOWN_REACH)
	for end: Vector2 in ends:
		_area = _area.merge(Rect2(end, Vector2.ZERO).grow(DEPOSIT_REACH))
	_grid.region = Rect2i(Vector2i.ZERO, Vector2i((_area.size / CELL).ceil()))
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()
	_grid.fill_weight_scale_region(_grid.region, OFF_ROAD)
	# La mer d'essai, sans île, n'a pas de relief.
	if map.islands.is_empty():
		return
	_survey(map)
	var middle: Vector2 = _area.get_center()
	var reach: float = _area.size.length() / 2.0
	for deposit: Deposit in map.deposits_within(middle, reach):
		_weigh(deposit.position, Forest.DEPOSIT_CLEARING, DEPOSIT_COST)
	for tree: int in map.forest().near(middle, reach):
		_weigh(map.forest().position_of(tree), CELL, TREE_COST)
	for port: Vector2 in map.all_ports():
		if port.distance_to(middle) < reach + PortPlan.CITADEL_FARTHEST:
			for cell: Vector2i in _cells_within(map.port_plan(port).reserve()):
				_grid.set_point_weight_scale(cell, maxf(
					_grid.get_point_weight_scale(cell), (1.0 + RESERVE_COST) * OFF_ROAD
				))


## Faux si ce point est trop près du bord pour qu'une route y mène, ou au-delà.
func covers(point: Vector2) -> bool:
	return _area.grow(-MARGIN).has_point(point)


## Ferme ces murs jusqu'à `open_walls` : x et y, puis le rayon.
func close_walls(walls: PackedVector3Array) -> void:
	for wall: Vector3 in walls:
		for cell: Vector2i in _cells_around(Vector2(wall.x, wall.y), wall.z):
			if not _grid.is_point_solid(cell):
				_grid.set_point_solid(cell)
				_closed.append(cell)


func open_walls() -> void:
	for cell: Vector2i in _closed:
		_grid.set_point_solid(cell, false)
	_closed.clear()


## Écarte les routes de ces terrains jusqu'à `forget` : l'une d'elles n'y entre que pour y finir,
## au plus court, ou s'il n'y a pas d'autre passage.
func avoid(grounds: Array[PackedVector2Array]) -> void:
	for ground: PackedVector2Array in grounds:
		for cell: Vector2i in _cells_within(ground):
			if cell not in _avoided:
				_avoided[cell] = _grid.get_point_weight_scale(cell)
				_grid.set_point_weight_scale(cell, maxf(_avoided[cell], (1.0 + RESERVE_COST) * OFF_ROAD))


func forget() -> void:
	for cell: Vector2i in _avoided:
		_grid.set_point_weight_scale(cell, _avoided[cell])
	_avoided.clear()


## Route d'une porte à l'autre, ou rien. `laid` contient les routes déjà tracées depuis
## cette porte : celle qui va du même côté est suivie jusqu'à un croisement.
func find_road(
	from: Doorway, to: Doorway, laid: Array[PackedVector2Array] = []
) -> PackedVector2Array:
	var first: Vector2i = _cell_at(from.step_out(THRESHOLD))
	var goal: Vector2i = _cell_at(to.step_out(THRESHOLD))
	if not _is_free(first) or not _is_free(goal):
		return []
	var trodden: Dictionary[Vector2i, float] = _tread(laid)
	var cells: Array[Vector2i] = _grid.get_id_path(first, goal)
	var road: PackedVector2Array = []
	if not cells.is_empty():
		var last: int = cells.rfind_custom(func(cell: Vector2i) -> bool: return cell in trodden)
		var points: PackedVector2Array = [from.step_out(THRESHOLD)]
		if last >= 0:
			road = _fork(laid, _center_of(cells[last]))
			points = [road[-1]]
			road = _shortened(road, FORK)
		for cell: Vector2i in cells.slice(last + 1 if last >= 0 else 1, -1):
			points.append(_center_of(cell))
		points.append(to.step_out(THRESHOLD))
		points = _straightened(points)
		points.insert(0, road[-1] if last >= 0 else from.place)
		points.append(to.place)
		road = road.slice(0, -1) + _lightened(_rounded(points))
	for cell: Vector2i in trodden:
		_grid.set_point_weight_scale(cell, trodden[cell])
	return road


func _is_free(cell: Vector2i) -> bool:
	return _grid.is_in_boundsv(cell) and not _grid.is_point_solid(cell)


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


func _survey(map: SeaMap) -> void:
	var heights: PackedFloat32Array = []
	var width: int = _grid.region.size.x + 1
	for row: int in _grid.region.size.y + 1:
		for column: int in width:
			heights.append(map.height_at(_area.position + Vector2(column, row) * CELL))
	for row: int in _grid.region.size.y:
		for column: int in _grid.region.size.x:
			var corner: int = row * width + column
			var corners: Array[float] = [
				heights[corner], heights[corner + 1],
				heights[corner + width], heights[corner + width + 1],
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


## Les cases de ce terrain, et celles d'où une route mordrait sur son bord.
func _cells_within(ground: PackedVector2Array) -> Array[Vector2i]:
	var box := Rect2(ground[0], Vector2.ZERO)
	for corner: Vector2 in ground:
		box = box.expand(corner)
	return _cells_around(box.get_center(), box.size.length() / 2.0 + VERGE).filter(
		func(cell: Vector2i) -> bool: return PortOutline.distance_to(ground, _center_of(cell)) < VERGE
	)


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
			for next: Vector2 in [points[index - 1], points[index + 1]]:
				var cut: float = minf(points[index].distance_to(next) * 0.25, LONGEST_CUT)
				road.append(points[index].move_toward(next, cut))
		road.append(points[-1])
		points = road
	return points


## La même courbe avec le moins de points possible : une route voyage dans chaque vue.
static func _lightened(points: PackedVector2Array) -> PackedVector2Array:
	var road: PackedVector2Array = [points[0]]
	var first: int = 0
	for index: int in range(1, points.size() - 1):
		for between: int in range(first + 1, index + 1):
			var foot: Vector2 = Geometry2D.get_closest_point_to_segment(
				points[between], points[first], points[index + 1]
			)
			if foot.distance_to(points[between]) > STRAIGHT:
				road.append(points[index])
				first = index
				break
	road.append(points[-1])
	return road


func _cell_at(point: Vector2) -> Vector2i:
	return Vector2i(((point - _area.position) / CELL).floor())


func _center_of(cell: Vector2i) -> Vector2:
	return _area.position + (Vector2(cell) + Vector2(0.5, 0.5)) * CELL
