class_name FarmTrails
extends Node3D
## Les chemins de terre d'un domaine : de la porte de la maison, de la scierie ou de la cabane à
## chaque extension, et jusqu'aux cultures. Ils contournent ce qui est bâti ou planté et se
## rejoignent quand ils vont du même côté. C'est du décor : aucune règle n'en dépend.

## Demi-largeur d'un chemin.
const HALF_WIDTH: float = 0.4
## Case où l'on cherche un passage.
const CELL: float = 0.5
## Du milieu d'une maison d'exploitation au seuil où commencent ses chemins.
const THRESHOLD: float = 2.8
## Ce qu'elle occupe autour de son milieu.
const HOUSE_WALL: float = 2.2
## Part du rayon d'une extension que ses murs prennent, puis celle où son chemin s'arrête.
const WALL: float = 0.7
const FOOT: float = 0.35
## Entre un chemin et une culture.
const VERGE: float = 0.6
## Ce qu'il fait tout droit en sortant : la porte d'une scierie est au fond de sa halle.
const DOORWAY: float = 2.0
## Marcher sur un chemin déjà tracé coûte tant de fois moins : ils se rejoignent.
const TRODDEN: float = 0.35
const DRY: float = 0.12
## Un nouveau tracé arrondit ses angles.
const ROUNDS: int = 2

var _shown: Array = []
var _trails: Array[PackedVector2Array] = []
var _surface: MeshInstance3D


## `door` : d'où partent les chemins. `house` : le milieu de la maison à contourner, ou celui du
## domaine s'il n'en a pas. `more` : une extension en plus, celle que le joueur place.
## `ground` donne la hauteur du sol.
func show_trails(
	domain: FarmDomain, door: Doorway, house: Vector2, ground: Callable, more: ExtensionSpot = null
) -> void:
	var spots: Array[ExtensionSpot] = domain.spots.duplicate()
	if more != null:
		spots.append(more)
	var places: PackedVector2Array = []
	for spot: ExtensionSpot in spots:
		places.append(spot.place)
	# Le sol a pu être aplani depuis.
	var shown: Array = [door.place, door.outward, places] + Array(places).map(ground)
	if shown == _shown:
		return
	_shown = shown
	_trails.clear()
	if not spots.is_empty():
		_trails.assign(_trace(domain, door, house, spots, ground, more))
	if _surface != null:
		remove_child(_surface)
		_surface.queue_free()
		_surface = null
	if not _trails.is_empty():
		_surface = RoadMesh.build(TrailNetwork.new(_trails, HALF_WIDTH), ground)
		add_child(_surface)


## Un chemin par extension que l'on peut rejoindre, puis celui des cultures.
func trails() -> Array[PackedVector2Array]:
	return _trails


## La porte de la maison d'une cour. `turn` : quarts de tour choisis par le joueur.
static func door_of(yard: FarmYard, turn: int) -> Doorway:
	var yaw: float = FarmhouseNode.home_yaw(yard.outward, turn)
	return Doorway.create(yard.place, Vector2(sin(yaw), cos(yaw)), THRESHOLD)


static func _trace(
	domain: FarmDomain, door: Doorway, house: Vector2, spots: Array[ExtensionSpot],
	ground: Callable, more: ExtensionSpot
) -> Array[PackedVector2Array]:
	var fields: Array[PackedVector2Array] = domain.worked_grounds(more)
	var grid: AStarGrid2D = _grid_of(domain.outline(more), door)
	for y: int in range(grid.region.position.y, grid.region.end.y):
		for x: int in range(grid.region.position.x, grid.region.end.x):
			var point: Vector2 = Vector2(x, y) * CELL
			if point.distance_to(house) < HOUSE_WALL or (ground.call(point) as float) < DRY:
				grid.set_point_solid(Vector2i(x, y))
	for field: PackedVector2Array in fields:
		_plough(grid, field)
	# On sort d'abord tout droit, entre les murs s'il le faut.
	for step: int in ceili(DOORWAY / CELL):
		var middle: Vector2i = _cell_of(door.step_out(step * CELL))
		for aside: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if grid.is_in_boundsv(middle + aside):
				grid.set_point_solid(middle + aside, false)
	# Du plus proche au plus lointain : les suivants prennent les chemins déjà tracés.
	spots.sort_custom(func(one: ExtensionSpot, other: ExtensionSpot) -> bool:
		return one.place.distance_to(door.place) < other.place.distance_to(door.place))
	var found: Array[PackedVector2Array] = []
	for spot: ExtensionSpot in spots:
		var walls: Array[Vector2i] = []
		for other: ExtensionSpot in spots:
			if other != spot:
				walls.append_array(_close(grid, other))
		var trail: PackedVector2Array = _walk(grid, door, spot.place)
		for wall: Vector2i in walls:
			grid.set_point_solid(wall, false)
		if trail.size() > 1:
			found.append(_short_of(trail, spot.radius() * FOOT))
	if not fields.is_empty():
		var edge: Vector2 = _nearest_on(fields[0], door.place)
		if edge.distance_to(door.place) > HALF_WIDTH * 2.0:
			found.append(PackedVector2Array([door.place, edge]))
	return found


## Ferme une culture et son bord.
static func _plough(grid: AStarGrid2D, field: PackedVector2Array) -> void:
	var area := Rect2(field[0], Vector2.ZERO)
	for corner: Vector2 in field:
		area = area.expand(corner)
	area = area.grow(VERGE)
	var box: Rect2i = Rect2i((area.position / CELL).ceil(), (area.size / CELL).ceil()).intersection(
		grid.region
	)
	for y: int in range(box.position.y, box.end.y):
		for x: int in range(box.position.x, box.end.x):
			if FarmDomain.distance_to(field, Vector2(x, y) * CELL) < VERGE:
				grid.set_point_solid(Vector2i(x, y))


static func _grid_of(outline: PackedVector2Array, door: Doorway) -> AStarGrid2D:
	var area := Rect2(door.place, Vector2.ZERO)
	for corner: Vector2 in outline:
		area = area.expand(corner)
	var grid := AStarGrid2D.new()
	grid.region = Rect2i((area.position / CELL).floor(), (area.size / CELL).ceil() + Vector2.ONE * 2.0)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	return grid


## Ferme les murs de cette extension, et rend les cases qui étaient libres.
static func _close(grid: AStarGrid2D, spot: ExtensionSpot) -> Array[Vector2i]:
	var closed: Array[Vector2i] = []
	var reach: int = ceili(spot.radius() * WALL / CELL)
	var middle: Vector2i = _cell_of(spot.place)
	for y: int in range(-reach, reach + 1):
		for x: int in range(-reach, reach + 1):
			var cell: Vector2i = middle + Vector2i(x, y)
			if (
				grid.is_in_boundsv(cell) and not grid.is_point_solid(cell)
				and (Vector2(cell) * CELL).distance_to(spot.place) < spot.radius() * WALL
			):
				grid.set_point_solid(cell)
				closed.append(cell)
	return closed


static func _walk(grid: AStarGrid2D, door: Doorway, to: Vector2) -> PackedVector2Array:
	var start: Vector2i = _cell_of(door.place)
	var end: Vector2i = _cell_of(to)
	if not (grid.is_in_boundsv(start) and grid.is_in_boundsv(end)):
		return []
	var way: Array[Vector2i] = grid.get_id_path(start, end)
	var points: PackedVector2Array = []
	for index: int in way.size():
		grid.set_point_weight_scale(way[index], TRODDEN)
		# Un point sur trois suffit : l'arrondi efface les marches de la grille.
		if index % 3 == 0 or index == way.size() - 1:
			points.append(Vector2(way[index]) * CELL)
	if points.size() < 2:
		return []
	points[0] = door.place
	points[-1] = to
	for round: int in ROUNDS:
		var soft: PackedVector2Array = [points[0]]
		for index: int in points.size() - 1:
			soft.append(points[index].lerp(points[index + 1], 0.25))
			soft.append(points[index].lerp(points[index + 1], 0.75))
		soft.append(points[-1])
		points = soft
	return points


## Ce chemin, arrêté à cette distance de son bout.
static func _short_of(trail: PackedVector2Array, gap: float) -> PackedVector2Array:
	var end: Vector2 = trail[-1]
	while trail.size() > 2 and trail[-1].distance_to(end) < gap:
		trail.remove_at(trail.size() - 1)
	return trail


static func _nearest_on(field: PackedVector2Array, point: Vector2) -> Vector2:
	var best: Vector2 = field[0]
	for index: int in field.size():
		var foot: Vector2 = Geometry2D.get_closest_point_to_segment(
			point, field[index], field[(index + 1) % field.size()]
		)
		if foot.distance_to(point) < best.distance_to(point):
			best = foot
	return best


static func _cell_of(point: Vector2) -> Vector2i:
	return Vector2i((point / CELL).round())
