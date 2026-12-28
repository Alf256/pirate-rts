class_name FarmTrails
extends Node3D
## Les chemins de terre d'un domaine : de la porte de la maison, de la scierie ou de la cabane à
## celle de chaque extension, et entre les champs. Ils contournent ce qui est bâti ou planté et se
## rejoignent quand ils vont du même côté. C'est du décor : aucune règle n'en dépend.

## D'où partent les chemins d'un domaine.
class Home:
	extends RefCounted
	## Le seuil, et la direction par laquelle on en sort.
	var door: Doorway
	## Le milieu de la maison, de la halle ou de la cabane.
	var place: Vector2
	## Son tour sur la carte, comme dans le jeu.
	var yaw: float
	## Vers le fond de la cour, ou zéro sans cour.
	var outward := Vector2.ZERO
	var faction: int

## Demi-largeur d'un chemin.
const HALF_WIDTH: float = 0.4
## Case où l'on cherche un passage.
const CELL: float = 0.5
## Du milieu d'une maison d'exploitation au seuil où commencent ses chemins.
const THRESHOLD: float = 2.8
## Ce qu'elle occupe autour de son milieu.
const HOUSE_WALL: float = 2.2
## Part du rayon d'une extension que ses murs prennent, puis celle où est sa porte.
const WALL: float = 0.7
const FOOT: float = 0.1
## Du bord de ces murs au point où l'on tourne vers la porte.
const PORCH: float = 0.3
## Sa porte n'est pas au milieu de sa façade : à côté de son four.
const BAKERY_DOOR: float = -0.58
## Celles que l'on aborde de n'importe quel côté : une roue, des semis, des bassins.
const OPEN_EXTENSIONS: Array[int] = [
	FarmExtension.WATER_SAW, FarmExtension.NURSERY, FarmExtension.INDIGO_WORKS,
]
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


## `more` : une extension en plus, celle que le joueur place. `ground` donne la hauteur du sol.
func show_trails(
	domain: FarmDomain, from: Home, ground: Callable, more: ExtensionSpot = null
) -> void:
	var spots: Array[ExtensionSpot] = domain.spots.duplicate()
	if more != null:
		spots.append(more)
	var places: PackedVector2Array = []
	var turns: PackedInt32Array = []
	for spot: ExtensionSpot in spots:
		places.append(spot.place)
		turns.append(spot.turn)
	# Le sol a pu être aplani depuis.
	var shown: Array = [from.door.place, from.door.outward, places, turns] + Array(places).map(ground)
	if shown == _shown:
		return
	_shown = shown
	_trails.clear()
	if not spots.is_empty():
		_trails.assign(_trace(domain, from, spots, ground, more))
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


## La maison d'une cour. `turn` : quarts de tour choisis par le joueur.
static func home_in(yard: FarmYard, turn: int, faction: int) -> Home:
	var home := Home.new()
	home.yaw = FarmhouseNode.home_yaw(yard.outward, turn)
	home.door = Doorway.create(yard.place, _facing(home.yaw), THRESHOLD)
	home.place = yard.place
	home.outward = yard.outward
	home.faction = faction
	return home


## Une scierie ou une cabane de pêcheur. `yaw` : le tour de son modèle.
static func home_of(domain: FarmDomain, yaw: float, faction: int) -> Home:
	var home := Home.new()
	home.yaw = yaw
	home.door = domain.entrance()
	home.place = domain.home
	home.faction = faction
	return home


## De quel côté est la porte de cette extension, ou zéro si elle n'en a pas.
static func front_of(spot: ExtensionSpot, home: Home) -> Vector2:
	if spot.extension in OPEN_EXTENSIONS:
		return Vector2.ZERO
	var front: Vector2 = _facing(
		ExtensionModels.yaw_of(spot.extension, home.outward, home.yaw, spot.turn)
	)
	# L'échelle du moulin des Pirates est derrière ses ailes.
	return -front if spot.extension == FarmExtension.MILL and home.faction == Faction.PIRATE else front


## Le milieu de la façade où est la porte, ramené au centre de l'extension.
static func _behind_door(spot: ExtensionSpot, front: Vector2) -> Vector2:
	if spot.extension != FarmExtension.BAKERY:
		return spot.place
	return spot.place + Vector2(front.y, -front.x) * BAKERY_DOOR


static func _facing(yaw: float) -> Vector2:
	return Vector2(sin(yaw), cos(yaw))


static func _trace(
	domain: FarmDomain, home: Home, spots: Array[ExtensionSpot], ground: Callable,
	more: ExtensionSpot
) -> Array[PackedVector2Array]:
	var door: Doorway = home.door
	var fields: Array[PackedVector2Array] = domain.worked_grounds(more)
	var grid: AStarGrid2D = _grid_of(domain.outline(more), door)
	for y: int in range(grid.region.position.y, grid.region.end.y):
		for x: int in range(grid.region.position.x, grid.region.end.x):
			var point: Vector2 = Vector2(x, y) * CELL
			if point.distance_to(home.place) < HOUSE_WALL or (ground.call(point) as float) < DRY:
				grid.set_point_solid(Vector2i(x, y))
	for field: PackedVector2Array in fields:
		_plough(grid, field)
	# On sort d'abord tout droit, entre les murs s'il le faut.
	for step: int in ceili(DOORWAY / CELL):
		_free(grid, door.step_out(step * CELL))
	# Du plus proche au plus lointain : les suivants prennent les chemins déjà tracés.
	spots.sort_custom(func(one: ExtensionSpot, other: ExtensionSpot) -> bool:
		return one.place.distance_to(door.place) < other.place.distance_to(door.place))
	var found: Array[PackedVector2Array] = []
	for spot: ExtensionSpot in spots:
		var front: Vector2 = front_of(spot, home)
		var walls: Array[Vector2i] = []
		for other: ExtensionSpot in spots:
			if other != spot or front != Vector2.ZERO:
				walls.append_array(_close(grid, other))
		var trail: PackedVector2Array
		if front == Vector2.ZERO:
			trail = _walk(grid, door, spot.place)
			if not trail.is_empty():
				trail = _short_of(trail, spot.radius() * WALL)
		else:
			# Devant la porte, puis tout droit jusqu'au seuil.
			var hall: Vector2 = _behind_door(spot, front)
			var porch: Vector2 = hall + front * (spot.radius() * WALL + PORCH)
			_free(grid, porch)
			trail = _walk(grid, door, porch)
			if not trail.is_empty():
				trail.append(hall + front * spot.radius() * FOOT)
		for wall: Vector2i in walls:
			grid.set_point_solid(wall, false)
		if trail.size() > 1:
			found.append(trail)
	var seam: PackedVector2Array = domain.field_seam(more)
	if not seam.is_empty():
		var way: Vector2 = (seam[1] - seam[0]).normalized()
		var entry: Vector2 = seam[0] - way * (VERGE + CELL)
		_free(grid, entry)
		var trail: PackedVector2Array = _walk(grid, door, entry)
		if not trail.is_empty():
			trail.append(seam[1] - way * VERGE)
			found.append(trail)
	elif not fields.is_empty():
		var edge: Vector2 = _nearest_on(fields[0], door.place)
		if edge.distance_to(door.place) > HALF_WIDTH * 2.0:
			found.append(PackedVector2Array([door.place, edge]))
	return found


## Ouvre cette case et ses voisines.
static func _free(grid: AStarGrid2D, place: Vector2) -> void:
	for aside: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var cell: Vector2i = _cell_of(place) + aside
		if grid.is_in_boundsv(cell):
			grid.set_point_solid(cell, false)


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
		var eased: PackedVector2Array = points.duplicate()
		for index: int in range(1, points.size() - 1):
			eased[index] = (points[index - 1] + points[index] * 2.0 + points[index + 1]) / 4.0
		points = eased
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
