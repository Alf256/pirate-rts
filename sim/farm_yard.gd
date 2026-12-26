class_name FarmYard
extends RefCounted
## La cour d'une exploitation : la maison au milieu, collée au gisement. Une seule clôture
## entoure un champ et sa cour ; celle d'une carrière ou d'une mine s'arrête à la roche.

## Du gisement au fond de la cour.
const DEPTH: float = 7.0
## Largeur de la cour d'une carrière ou d'une mine. Ailleurs, elle a celle de la clôture.
const WIDTH: float = 8.4

## Le milieu de la cour, où se tient la maison.
var place: Vector2
## Du gisement vers le fond de la cour.
var outward: Vector2
var width: float = WIDTH


## `reach` : du milieu du gisement au bord où commence la cour.
static func create(deposit: Vector2, direction: Vector2, reach: float, breadth: float) -> FarmYard:
	var yard := FarmYard.new()
	yard.outward = direction
	yard.place = deposit + direction * (reach + DEPTH / 2.0)
	yard.width = breadth
	return yard


## 0 à l'intérieur.
func distance_to(point: Vector2) -> float:
	var spot: Vector2 = (point - place).rotated(-outward.angle()).abs()
	return (spot - Vector2(DEPTH, width) / 2.0).max(Vector2.ZERO).length()


## Du milieu à un angle.
func reach() -> float:
	return Vector2(DEPTH, width).length() / 2.0


## Les angles et le milieu des côtés.
func edges() -> PackedVector2Array:
	var found: PackedVector2Array = []
	for side: Vector2 in [
		Vector2(1, 1), Vector2(1, 0), Vector2(1, -1), Vector2(0, -1), Vector2(-1, -1),
		Vector2(-1, 0), Vector2(-1, 1), Vector2(0, 1),
	]:
		found.append(place + (side * Vector2(DEPTH, width) / 2.0).rotated(outward.angle()))
	return found


## Ce qu'une route contourne : x et y, puis le rayon.
func walls() -> PackedVector3Array:
	var found: PackedVector3Array = []
	var along: Vector2 = outward.orthogonal()
	var spread: float = (width - DEPTH) / 2.0
	for step: float in [-1.0, 0.0, 1.0]:
		var middle: Vector2 = place + along * spread * step
		found.append(Vector3(middle.x, middle.y, DEPTH / 2.0 + RoadGround.VERGE))
	for corner: Vector2 in [Vector2(1, 1), Vector2(1, -1)]:
		var spot: Vector2 = place + (
			corner * (Vector2(DEPTH, width) / 2.0 - Vector2.ONE * FarmGate.ROOM)
		).rotated(outward.angle())
		found.append(Vector3(
			spot.x, spot.y, FarmGate.ROOM * sqrt(2.0) + RoadGround.VERGE
		))
	return found
