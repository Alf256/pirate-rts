class_name SeaMap
extends RefCounted
## Géographie fixe d'une partie, connue de tous les joueurs dès le départ.
## X va vers l'est, Y vers le sud. Le bord est mène en Europe.

var bounds: Rect2
## Contours des îles et des côtes.
var islands: Array[PackedVector2Array] = []
## Emplacements libres au départ, posés sur la côte.
var port_sites: Array[Vector2] = []
## Faux sur la mer d'essai : le hasard des tempêtes y fausserait les tests.
var has_storms: bool = false
## Ports de départ, posés sur la côte, et navires de départ, au large de chacun.
var start_ports: Array[Vector2] = []
var start_positions: Array[Vector2] = []
## Gisements, à l'intérieur des îles.
var deposits: Array[Deposit] = []
## Terrains plats et dégagés, au moins un par île.
var plains: Array[Plain] = []


## Mer sans île, pour jouer une règle sans la géographie.
static func open_sea() -> SeaMap:
	var map := SeaMap.new()
	map.bounds = Rect2(-5000, -5000, 10000, 10000)
	return map


## Remplace Geometry2D.is_point_in_polygon, qui répond parfois « dedans » pour un
## point extérieur quand son rayon passe par un sommet.
static func is_inside(point: Vector2, polygon: PackedVector2Array) -> bool:
	var inside: bool = false
	var previous: Vector2 = polygon[polygon.size() - 1]
	for corner: Vector2 in polygon:
		if (corner.y > point.y) != (previous.y > point.y):
			var ratio: float = (point.y - corner.y) / (previous.y - corner.y)
			if point.x < corner.x + ratio * (previous.x - corner.x):
				inside = not inside
		previous = corner
	return inside


func is_land(point: Vector2) -> bool:
	for island: PackedVector2Array in islands:
		if is_inside(point, island):
			return true
	return false


func deposits_within(center: Vector2, reach: float) -> Array[Deposit]:
	return deposits.filter(
		func(deposit: Deposit) -> bool: return deposit.position.distance_to(center) <= reach
	)


func europe_edge_x() -> float:
	return bounds.end.x


func closest_coast_point(point: Vector2) -> Vector2:
	var closest: Vector2 = point
	var closest_distance: float = INF
	for island: PackedVector2Array in islands:
		for index: int in island.size():
			var candidate: Vector2 = Geometry2D.get_closest_point_to_segment(
				point, island[index], island[(index + 1) % island.size()]
			)
			var distance: float = point.distance_to(candidate)
			if distance < closest_distance:
				closest = candidate
				closest_distance = distance
	return closest
