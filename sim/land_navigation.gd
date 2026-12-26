class_name LandNavigation
extends RefCounted
## Dit où des soldats peuvent marcher et par quel chemin. Ils contournent la mer, les
## falaises et les parois, les ports et les bâtiments. Chaque île a sa grille, calée sur
## son relief et calculée quand on s'en sert.

const CELL: float = Relief.CELL_SIZE
## Points du relief d'un bord à l'autre d'une case.
const HEIGHTS_PER_CELL: int = 2
## Sol le plus bas et pente la plus raide où l'on marche.
const LOWEST_GROUND: float = 0.2
const STEEPEST: float = 1.6
## Cases d'un terrain où cela vaut la peine d'aller.
const SMALLEST_GROUND: int = 60
## Une plage est basse : on y passe d'un navire à la terre.
const BEACH_HEIGHT: float = 2.5
## Place d'un soldat à côté d'un mur.
const ELBOW_ROOM: float = 1.0
const NOWHERE: Vector2 = Vector2.INF
const NEIGHBOURS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]


class IslandGrid:
	extends RefCounted
	var relief: Relief
	var astar := AStarGrid2D.new()
	var origin: Vector2
	## Cases occupées par des ports et des bâtiments.
	var taken: Array[Vector2i] = []

	func cell_at(point: Vector2) -> Vector2i:
		return Vector2i(((point - origin) / CELL).floor())

	func center_of(cell: Vector2i) -> Vector2:
		return origin + (Vector2(cell) + Vector2(0.5, 0.5)) * CELL

	func is_free(cell: Vector2i) -> bool:
		return astar.is_in_boundsv(cell) and not astar.is_point_solid(cell)


var _map: SeaMap
var _grids: Dictionary[int, IslandGrid] = {}
## Ports et bâtiments : x et y, puis le rayon.
var _obstacles: PackedVector3Array = []


func _init(map: SeaMap) -> void:
	_map = map


static func obstacles_of(state: Match) -> PackedVector3Array:
	var found: PackedVector3Array = []
	for port: Port in state.ports.values():
		found.append(Vector3(port.position.x, port.position.y, state.balance.port_radius))
		for index: int in port.buildings.size():
			var place: Vector2 = port.building_places[index]
			if PortWing.PIECES.has(port.buildings[index]):
				found.append_array(Doorway.walls_of(
					state.map, port.buildings[index], place, state.balance
				))
			else:
				found.append(Vector3(place.x, place.y, state.balance.radius_of(port.buildings[index])))
	return found


## À appeler avant de chercher un chemin.
func set_obstacles(obstacles: PackedVector3Array) -> void:
	if obstacles == _obstacles:
		return
	_obstacles = obstacles
	for grid: IslandGrid in _grids.values():
		_mark_obstacles(grid)


func is_walkable(point: Vector2) -> bool:
	if _map.islands.is_empty():
		return _is_clear_of_obstacles(point)
	var grid: IslandGrid = _grid_at(point)
	return grid != null and grid.is_free(grid.cell_at(point))


## Point où l'on peut marcher le plus proche, ou `NOWHERE` au-delà de `reach`. Il reste
## sur l'île visée. `beach_only` : une plage, où un navire peut approcher.
func nearest_walkable(point: Vector2, reach: float, beach_only: bool = false) -> Vector2:
	if _map.islands.is_empty():
		return _beside_obstacles(point, reach)
	if not beach_only and is_walkable(point):
		return point
	var best: Vector2 = NOWHERE
	var best_distance: float = reach
	for index: int in _islands_near(point, reach):
		var grid: IslandGrid = _grid(index)
		var middle: Vector2i = grid.cell_at(point)
		var radius: int = ceili(reach / CELL)
		for x: int in range(middle.x - radius, middle.x + radius + 1):
			for y: int in range(middle.y - radius, middle.y + radius + 1):
				var cell := Vector2i(x, y)
				var center: Vector2 = grid.center_of(cell)
				var distance: float = center.distance_to(point)
				if distance > best_distance or not grid.is_free(cell):
					continue
				if beach_only and grid.relief.height_at(center) > BEACH_HEIGHT:
					continue
				best = center
				best_distance = distance
	return best


## Étapes jusqu'à `to`, sans le départ. Vide s'il n'y a pas de chemin.
func find_route(from: Vector2, to: Vector2) -> Array[Vector2]:
	if _map.islands.is_empty():
		return [to]
	var grid: IslandGrid = _grid_at(to)
	if grid == null or not (is_walkable(from) and is_walkable(to)):
		return []
	var start: Vector2i = grid.cell_at(from)
	if not grid.is_free(start):
		return []
	var cells: Array[Vector2i] = grid.astar.get_id_path(start, grid.cell_at(to))
	if cells.is_empty():
		return []
	var points: Array[Vector2] = []
	for cell: Vector2i in cells.slice(1, -1):
		points.append(grid.center_of(cell))
	points.append(to)
	return _straighten(grid, from, points)


## Retire les étapes inutiles : ne garde un point que si le suivant est masqué.
func _straighten(grid: IslandGrid, from: Vector2, points: Array[Vector2]) -> Array[Vector2]:
	var route: Array[Vector2] = []
	var anchor: Vector2 = from
	for index: int in points.size() - 1:
		if not _is_clear(grid, anchor, points[index + 1]):
			anchor = points[index]
			route.append(anchor)
	route.append(points.back())
	return route


func _is_clear(grid: IslandGrid, from: Vector2, to: Vector2) -> bool:
	var samples: int = maxi(ceili(from.distance_to(to) / (CELL / 4.0)), 1)
	for index: int in samples + 1:
		if not grid.is_free(grid.cell_at(from.lerp(to, float(index) / samples))):
			return false
	return true


## Grille de l'île où l'on peut marcher en ce point, ou null.
func _grid_at(point: Vector2) -> IslandGrid:
	for index: int in _islands_near(point, 0.0):
		var grid: IslandGrid = _grid(index)
		if grid.is_free(grid.cell_at(point)):
			return grid
	return null


func _islands_near(point: Vector2, reach: float) -> Array[int]:
	var found: Array[int] = []
	var reliefs: Array[Relief] = _map.reliefs()
	for index: int in reliefs.size():
		if reliefs[index].area().grow(reach).has_point(point):
			found.append(index)
	return found


func _grid(index: int) -> IslandGrid:
	if not _grids.has(index):
		_grids[index] = _build(_map.reliefs()[index])
	return _grids[index]


func _build(relief: Relief) -> IslandGrid:
	var grid := IslandGrid.new()
	grid.relief = relief
	grid.origin = relief.area().position
	grid.astar.region = Rect2i(Vector2i.ZERO, (relief.grid_size() - Vector2i.ONE) / HEIGHTS_PER_CELL)
	grid.astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.astar.update()
	grid.astar.fill_solid_region(grid.astar.region)
	for cell: Vector2i in _open_ground(_gentle_cells(relief, grid.astar.region.size)):
		grid.astar.set_point_solid(cell, false)
	_mark_obstacles(grid)
	return grid


## Cases sèches et assez plates, d'après la hauteur de leurs quatre coins.
static func _gentle_cells(relief: Relief, size: Vector2i) -> Dictionary[Vector2i, bool]:
	var heights: PackedFloat32Array = relief.heights()
	var columns: int = relief.grid_size().x
	var steepest: float = (STEEPEST * CELL) ** 2
	var gentle: Dictionary[Vector2i, bool] = {}
	for y: int in size.y:
		var corner: int = y * HEIGHTS_PER_CELL * columns
		var below: int = corner + HEIGHTS_PER_CELL * columns
		for x: int in size.x:
			var here: float = heights[corner]
			var east: float = heights[corner + HEIGHTS_PER_CELL]
			var south: float = heights[below]
			if (
				minf(minf(here, east), minf(south, heights[below + HEIGHTS_PER_CELL])) >= LOWEST_GROUND
				and (east - here) ** 2 + (south - here) ** 2 <= steepest
			):
				gentle[Vector2i(x, y)] = true
			corner += HEIGHTS_PER_CELL
			below += HEIGHTS_PER_CELL
	return gentle


## Les terrains assez grands d'un seul tenant, sans les replats perdus dans la montagne
## ou au pied d'une falaise.
static func _open_ground(left: Dictionary[Vector2i, bool]) -> Array[Vector2i]:
	var ground: Array[Vector2i] = []
	for first: Vector2i in left.keys():
		if not left.erase(first):
			continue
		var area: Array[Vector2i] = [first]
		var reached: int = 0
		while reached < area.size():
			var cell: Vector2i = area[reached]
			reached += 1
			for step: Vector2i in NEIGHBOURS:
				if left.erase(cell + step):
					area.append(cell + step)
		if area.size() >= SMALLEST_GROUND:
			ground.append_array(area)
	return ground


func _mark_obstacles(grid: IslandGrid) -> void:
	for cell: Vector2i in grid.taken:
		grid.astar.set_point_solid(cell, false)
	grid.taken.clear()
	for obstacle: Vector3 in _obstacles:
		var center := Vector2(obstacle.x, obstacle.y)
		var radius: float = obstacle.z + ELBOW_ROOM
		var reach := Vector2.ONE * radius
		var first: Vector2i = grid.cell_at(center - reach)
		var last: Vector2i = grid.cell_at(center + reach)
		for x: int in range(first.x, last.x + 1):
			for y: int in range(first.y, last.y + 1):
				var cell := Vector2i(x, y)
				if grid.is_free(cell) and grid.center_of(cell).distance_to(center) <= radius:
					grid.astar.set_point_solid(cell)
					grid.taken.append(cell)


func _is_clear_of_obstacles(point: Vector2) -> bool:
	for obstacle: Vector3 in _obstacles:
		if point.distance_to(Vector2(obstacle.x, obstacle.y)) < obstacle.z + ELBOW_ROOM:
			return false
	return true


## Sur la mer d'essai, sans île, on marche partout sauf dans un port ou un bâtiment.
func _beside_obstacles(point: Vector2, reach: float) -> Vector2:
	for obstacle: Vector3 in _obstacles:
		var center := Vector2(obstacle.x, obstacle.y)
		var radius: float = obstacle.z + ELBOW_ROOM
		if point.distance_to(center) < radius:
			var away: Vector2 = center.direction_to(point) if point != center else Vector2.DOWN
			var place: Vector2 = center + away * (radius + 0.1)
			return place if place.distance_to(point) <= reach else NOWHERE
	return point
