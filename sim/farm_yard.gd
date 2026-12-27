class_name FarmYard
extends RefCounted
## La cour d'une exploitation : la maison au milieu, collée au gisement. Une seule clôture
## entoure un champ et sa cour ; celle d'une carrière ou d'une mine s'arrête à la roche. Au champ
## de nourriture, elle garde de quoi s'agrandir d'un côté, pour un moulin ; à la carrière, pour
## une indigoterie, qui tient la même place.

## Du gisement au fond de la cour.
const DEPTH: float = 7.0
## Largeur de la cour d'une carrière ou d'une mine. Ailleurs, elle a celle de la clôture.
const WIDTH: float = 8.4
## Ce qu'un moulin ajoute à la largeur de la cour, et l'espace que prennent ses ailes.
const MILL_WIDTH: float = 6.0
const MILL_ROOM: float = 3.0

## Le milieu de la cour, où se tient la maison.
var place: Vector2
## Du gisement vers le fond de la cour.
var outward: Vector2
var width: float = WIDTH
## Le côté du moulin : 1 vers `outward.orthogonal()`, -1 à l'opposé, 0 sans place pour lui.
var mill_side: int = 0


## `reach` : du milieu du gisement au bord où commence la cour.
static func create(deposit: Vector2, direction: Vector2, reach: float, breadth: float) -> FarmYard:
	var yard := FarmYard.new()
	yard.outward = direction
	yard.place = deposit + direction * (reach + DEPTH / 2.0)
	yard.width = breadth
	return yard


## Où se bâtit le moulin, au milieu de son côté.
func mill_place() -> Vector2:
	return place + outward.orthogonal() * mill_side * (width + MILL_WIDTH) / 2.0


## Le milieu et la taille de la cour, place du moulin comprise.
func middle() -> Vector2:
	return place + outward.orthogonal() * mill_side * MILL_WIDTH / 2.0


func full_size() -> Vector2:
	return Vector2(DEPTH, width + MILL_WIDTH * absi(mill_side))


## 0 à l'intérieur.
func distance_to(point: Vector2) -> float:
	var spot: Vector2 = (point - middle()).rotated(-outward.angle()).abs()
	return (spot - full_size() / 2.0).max(Vector2.ZERO).length()


## De la maison à un angle, sans la place du moulin.
func reach() -> float:
	return Vector2(DEPTH, width).length() / 2.0


## Les angles et le milieu des côtés.
func edges() -> PackedVector2Array:
	var found: PackedVector2Array = []
	for side: Vector2 in [
		Vector2(1, 1), Vector2(1, 0), Vector2(1, -1), Vector2(0, -1), Vector2(-1, -1),
		Vector2(-1, 0), Vector2(-1, 1), Vector2(0, 1),
	]:
		found.append(middle() + (side * full_size() / 2.0).rotated(outward.angle()))
	return found


## Ce qu'une route contourne : x et y, puis le rayon.
func walls() -> PackedVector3Array:
	var found: PackedVector3Array = []
	var along: Vector2 = outward.orthogonal()
	var spread: float = (full_size().y - DEPTH) / 2.0
	var steps: int = maxi(ceili(spread * 2.0 / DEPTH * 2.0), 2)
	for step: int in steps + 1:
		var spot: Vector2 = middle() + along * spread * (2.0 * step / steps - 1.0)
		found.append(Vector3(spot.x, spot.y, DEPTH / 2.0 + RoadGround.VERGE))
	for corner: Vector2 in [Vector2(1, 1), Vector2(1, -1)]:
		var spot: Vector2 = middle() + (
			corner * (full_size() / 2.0 - Vector2.ONE * FarmGate.ROOM)
		).rotated(outward.angle())
		found.append(Vector3(
			spot.x, spot.y, FarmGate.ROOM * sqrt(2.0) + RoadGround.VERGE
		))
	return found
