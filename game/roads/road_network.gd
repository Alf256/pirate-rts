class_name RoadNetwork
extends RefCounted
## Les routes d'un port, réunies en une seule chaussée : deux routes qui se suivent n'en
## font qu'une, un croisement s'arrondit, et une petite place termine chacune.

const HALF_WIDTH: float = 0.7
## Rayon de la place devant un bâtiment desservi.
const SQUARE: float = 1.2
## Au bout, la chaussée s'avance encore tout droit jusqu'au seuil, large d'autant de part et
## d'autre.
const APRON: float = 0.6
const APRON_WIDTH: float = 0.9
## Écart entre deux points du sol où la distance au bord est connue.
const CELL: float = 0.35
## Au-delà du bord, la terre tassée se fond dans l'herbe.
const SHOULDER: float = 0.35
## Plus il est grand, plus un croisement s'arrondit.
const FILLET: float = 0.5
const SAMPLE: float = 0.6
const TOUCHING: float = 0.02

## Le camp qui l'a pavée.
var faction: int
## Tronçons sans partie commune, du départ vers les bâtiments.
var branches: Array[PackedVector2Array] = []
var squares: PackedVector2Array = []
## Les entrées que les routes relient, tournées vers la chaussée.
var doors: Array[Doorway] = []

## Distance au bord de la chaussée, négative dessus, par point du sol.
var _edges: Dictionary[Vector2i, float] = {}


func _init(roads: Array[PackedVector2Array], paver: int = Faction.FRENCH) -> void:
	faction = FactionLook.of(paver)
	for road: PackedVector2Array in roads:
		squares.append(road[-1])
		if doors.is_empty():
			doors.append(Doorway.create(road[0], road[1] - road[0], 0.0))
		doors.append(Doorway.create(road[-1], road[-2] - road[-1], 0.0))
		var branch: PackedVector2Array = _new_part(road)
		if branch.size() > 1:
			branches.append(branch)
	for branch: PackedVector2Array in branches:
		var near: Dictionary[Vector2i, float] = {}
		var points: PackedVector2Array = spread(branch, SAMPLE)
		for index: int in range(1, points.size()):
			_measure(points[index - 1], points[index], HALF_WIDTH, near)
		_join(near)
	for square: Vector2 in squares:
		var near: Dictionary[Vector2i, float] = {}
		_measure(square, square, SQUARE, near)
		_join(near)
	for door: Doorway in doors:
		var near: Dictionary[Vector2i, float] = {}
		_measure(door.place, door.step_out(-APRON), APRON_WIDTH, near)
		_join(near)


## La même route, avec un point tous les `step`.
static func spread(road: PackedVector2Array, step: float) -> PackedVector2Array:
	var points: PackedVector2Array = [road[0]]
	for index: int in range(1, road.size()):
		while points[-1].distance_to(road[index]) > step:
			points.append(points[-1].move_toward(road[index], step))
	points.append(road[-1])
	return points


## Points du sol dont dépend la chaussée, bas-côtés compris.
func corners() -> Array[Vector2i]:
	return _edges.keys()


func edge_of(corner: Vector2i) -> float:
	return _edges.get(corner, SHOULDER)


## Distance au bord de la chaussée en ce point, négative dessus.
func edge_at(point: Vector2) -> float:
	var place: Vector2 = point / CELL
	var corner := Vector2i(place.floor())
	var share: Vector2 = place - Vector2(corner)
	return lerpf(
		lerpf(edge_of(corner), edge_of(corner + Vector2i(1, 0)), share.x),
		lerpf(edge_of(corner + Vector2i(0, 1)), edge_of(corner + Vector2i(1, 1)), share.x),
		share.y
	)


## Vrai entre la chaussée et une entrée. `margin` : de quoi laisser aussi libres ses abords.
func is_before_door(point: Vector2, margin: float = 0.0) -> bool:
	for door: Doorway in doors:
		var way: Vector2 = point - door.place
		var inside: float = -way.dot(door.outward)
		if (
			inside > -margin and inside < SQUARE * 2.0 + margin
			and absf(way.cross(door.outward)) < SQUARE + SHOULDER + margin
		):
			return true
	return false


## Direction qui s'éloigne de la chaussée.
func away_at(point: Vector2) -> Vector2:
	return Vector2(
		edge_at(point + Vector2(CELL, 0)) - edge_at(point - Vector2(CELL, 0)),
		edge_at(point + Vector2(0, CELL)) - edge_at(point - Vector2(0, CELL))
	).normalized()


## Ce que cette route ajoute à celles d'avant, depuis le croisement.
func _new_part(road: PackedVector2Array) -> PackedVector2Array:
	var first: int = 0
	while first < road.size() - 1 and _is_laid(road[first + 1]):
		first += 1
	return road.slice(first)


func _is_laid(point: Vector2) -> bool:
	for branch: PackedVector2Array in branches:
		for index: int in range(1, branch.size()):
			var foot: Vector2 = Geometry2D.get_closest_point_to_segment(
				point, branch[index - 1], branch[index]
			)
			if foot.distance_to(point) < TOUCHING:
				return true
	return false


func _measure(from: Vector2, to: Vector2, half_width: float, near: Dictionary[Vector2i, float]) -> void:
	var reach: float = half_width + SHOULDER + FILLET
	var area: Rect2 = Rect2(from, Vector2.ZERO).expand(to).grow(reach)
	var first := Vector2i((area.position / CELL).ceil())
	var last := Vector2i((area.end / CELL).floor())
	for x: int in range(first.x, last.x + 1):
		for y: int in range(first.y, last.y + 1):
			var corner := Vector2i(x, y)
			var point: Vector2 = Vector2(corner) * CELL
			var edge: float = point.distance_to(
				Geometry2D.get_closest_point_to_segment(point, from, to)
			) - half_width
			if edge < near.get(corner, SHOULDER + FILLET):
				near[corner] = edge


## Réunit ce tronçon aux autres. Deux bords proches se fondent l'un dans l'autre.
func _join(near: Dictionary[Vector2i, float]) -> void:
	for corner: Vector2i in near:
		var edge: float = near[corner]
		if _edges.has(corner):
			var other: float = _edges[corner]
			var blend: float = maxf(FILLET - absf(edge - other), 0.0) / FILLET
			edge = minf(edge, other) - blend * blend * FILLET / 4.0
		_edges[corner] = edge
