class_name SawmillYard
extends RefCounted
## Le domaine d'une scierie, clos comme celui d'un champ : la halle au milieu, la scie à eau et la
## pépinière de chaque côté. Cette place lui est gardée dès le début, ses extensions bâties ou
## non. En unités de carte.

## Du milieu de la halle à celui de chaque extension.
const ASIDE: float = 4.4
## De quoi contourner le domaine entier, coins compris.
const RADIUS: float = 7.4
## Une route laisse de côté chaque moitié du domaine : la place de deux cercles, vers l'avant et
## l'arrière de la scierie, puis leur rayon.
const WALLS: Array[float] = [1.3, -1.9]
const WALL: float = 1.7


## Milieux de la scie à eau et de la pépinière d'une scierie posée là.
static func sides(place: Vector2, heading: float) -> PackedVector2Array:
	var across: Vector2 = Vector2.from_angle(heading).orthogonal() * ASIDE
	return PackedVector2Array([place + across, place - across])


## Ce que les routes contournent, sans la halle : x et y, puis le rayon.
static func walls(place: Vector2, heading: float) -> PackedVector3Array:
	var found: PackedVector3Array = []
	for side: Vector2 in sides(place, heading):
		for along: float in WALLS:
			var spot: Vector2 = side + Vector2.from_angle(heading) * along
			found.append(Vector3(spot.x, spot.y, WALL))
	return found
