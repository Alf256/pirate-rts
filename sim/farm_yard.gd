class_name FarmYard
extends RefCounted
## La cour d'une exploitation : la maison au milieu, collée au gisement. Une seule clôture
## entoure un champ et sa cour ; celle d'une carrière ou d'une mine s'arrête à la roche. Au champ
## de nourriture, elle garde de quoi s'agrandir pour un moulin d'un côté et, de l'autre, un champ
## de blé aussi grand que le premier, avec une boulangerie derrière lui ; à la carrière, pour une
## indigoterie, à la place du moulin.

## Du gisement au fond de la cour.
const DEPTH: float = 7.0
## Largeur de la cour d'une carrière ou d'une mine. Ailleurs, elle a celle de la clôture.
const WIDTH: float = 8.4
## Ce qu'un moulin ajoute à la largeur de la cour, et l'espace que prennent ses ailes.
const MILL_WIDTH: float = 6.0
const MILL_ROOM: float = 3.0
## Ce que prend une boulangerie au milieu de son côté.
const BAKERY_ROOM: float = 3.0

## Le milieu de la cour, où se tient la maison.
var place: Vector2
## Du gisement vers le fond de la cour.
var outward: Vector2
var width: float = WIDTH
## Du milieu du gisement au bord où commence la cour.
var field_reach: float = 0.0
## Le côté du moulin : 1 vers `outward.orthogonal()`, -1 à l'opposé, 0 sans place pour lui.
var mill_side: int = 0
## Garde-t-elle, à l'opposé du moulin, la place de son champ de blé et d'une boulangerie ?
var has_wheat: bool = false


static func create(deposit: Vector2, direction: Vector2, reach: float, breadth: float) -> FarmYard:
	var yard := FarmYard.new()
	yard.outward = direction
	yard.field_reach = reach
	yard.place = deposit + direction * (reach + DEPTH / 2.0)
	yard.width = breadth
	return yard


## Où se bâtit le moulin, au milieu de son côté.
func mill_place() -> Vector2:
	return place + outward.orthogonal() * mill_side * (width + MILL_WIDTH) / 2.0


## Où se bâtit la boulangerie, de l'autre côté de la maison. Il est aussi large qu'elle.
func bakery_place() -> Vector2:
	return place - outward.orthogonal() * mill_side * width


## Les côtés du premier champ où son ouverture ne peut pas être : la cour, puis le blé.
func taken_sides() -> PackedVector2Array:
	var sides: PackedVector2Array = [outward]
	if has_wheat:
		sides.append(-outward.orthogonal() * mill_side)
	return sides


## Le milieu du champ de blé, devant la boulangerie et contre le premier champ.
func wheat_place() -> Vector2:
	return bakery_place() - outward * (field_reach + DEPTH / 2.0)


## Le même que celui du premier champ, de sa profondeur à sa largeur.
func wheat_size() -> Vector2:
	return Vector2(field_reach * 2.0, width)


## Les places à aplanir ensemble pour le blé et la boulangerie.
func wheat_ground() -> PackedVector2Array:
	var found: PackedVector2Array = []
	var along: Vector2 = outward.orthogonal() * width * 0.35
	for side: int in [-1, 0, 1]:
		found.append(bakery_place() + along * side)
		# Jusqu'au pied de la clôture du fond.
		found.append(bakery_place() + along * side + outward * DEPTH * 0.35)
		for step: int in [-1, 0, 1]:
			found.append(wheat_place() + along * side + outward * field_reach * 0.65 * step)
	return found


## Le milieu et la taille de la cour, place du moulin et de la boulangerie comprise, sans le blé.
func middle() -> Vector2:
	return place + outward.orthogonal() * mill_side * (
		MILL_WIDTH - width * int(has_wheat)
	) / 2.0


func full_size() -> Vector2:
	return Vector2(DEPTH, width * (1 + int(has_wheat)) + MILL_WIDTH * absi(mill_side))


## 0 à l'intérieur, blé compris.
func distance_to(point: Vector2) -> float:
	var away: float = _distance_from(point, middle(), full_size())
	if has_wheat:
		away = minf(away, _distance_from(point, wheat_place(), wheat_size()))
	return away


## De la maison à un angle, sans la place des extensions.
func reach() -> float:
	return Vector2(DEPTH, width).length() / 2.0


## Les angles et le milieu des côtés, puis ceux du champ de blé.
func edges() -> PackedVector2Array:
	var found: PackedVector2Array = _edges_of(middle(), full_size())
	if has_wheat:
		found.append_array(_edges_of(wheat_place(), wheat_size()))
	return found


## Ce qu'une route contourne : x et y, puis le rayon.
func walls() -> PackedVector3Array:
	var found: PackedVector3Array = _walls_of(middle(), full_size(), [
		Vector2(1, 1), Vector2(1, -1),
	])
	if has_wheat:
		found.append_array(_walls_of(wheat_place(), wheat_size(), [
			Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1),
		]))
	return found


func _distance_from(point: Vector2, center: Vector2, size: Vector2) -> float:
	var spot: Vector2 = (point - center).rotated(-outward.angle()).abs()
	return (spot - size / 2.0).max(Vector2.ZERO).length()


func _edges_of(center: Vector2, size: Vector2) -> PackedVector2Array:
	var found: PackedVector2Array = []
	for side: Vector2 in [
		Vector2(1, 1), Vector2(1, 0), Vector2(1, -1), Vector2(0, -1), Vector2(-1, -1),
		Vector2(-1, 0), Vector2(-1, 1), Vector2(0, 1),
	]:
		found.append(center + (side * size / 2.0).rotated(outward.angle()))
	return found


## Des cercles en file dans la longueur, puis un petit dans chacun de ces angles.
func _walls_of(center: Vector2, size: Vector2, corners: Array[Vector2]) -> PackedVector3Array:
	var found: PackedVector3Array = []
	var along: Vector2 = outward if size.x > size.y else outward.orthogonal()
	var breadth: float = minf(size.x, size.y)
	var spread: float = (maxf(size.x, size.y) - breadth) / 2.0
	var steps: int = maxi(ceili(spread * 2.0 / breadth * 2.0), 2)
	for step: int in steps + 1:
		var spot: Vector2 = center + along * spread * (2.0 * step / steps - 1.0)
		found.append(Vector3(spot.x, spot.y, breadth / 2.0 + RoadGround.VERGE))
	for corner: Vector2 in corners:
		var spot: Vector2 = center + (
			corner * (size / 2.0 - Vector2.ONE * FarmGate.ROOM)
		).rotated(outward.angle())
		found.append(Vector3(
			spot.x, spot.y, FarmGate.ROOM * sqrt(2.0) + RoadGround.VERGE
		))
	return found
