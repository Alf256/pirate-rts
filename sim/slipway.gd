class_name Slipway
extends RefCounted
## Cale où un port construit ses navires. Elle ne dépend que de la côte et des bâtiments :
## l'hôte et le client du propriétaire trouvent la même.

## Du port au milieu de la cale, vers la mer puis de côté.
const REACH: Array[float] = [3.0, 5.0, 7.0, 9.0]
const ASIDE: float = 10.0
const HALF_LENGTH: float = 2.8
const HALF_WIDTH: float = 1.6
## Hauteur du tablier au-dessus de la mer, et de la coque au-dessus du tablier.
const DECK_HEIGHT: float = 0.8
const HULL_HEIGHT: float = 0.62
## Un bâtiment plus proche que cela gêne la cale.
const CLEARANCE: float = 7.5
## La caméra regarde toujours depuis là : du côté opposé, le port cacherait la cale.
const TOWARDS_CAMERA: Vector2 = Vector2(1, 1)
const HIDDEN_COST: float = 1.5

var place: Vector2
## L'avant vers la mer.
var heading: float
## De la mer à la ligne de flottaison du navire posé dessus.
var height: float


## Au bout du chantier naval, sinon à côté du port. `town` : places bâties ou en chantier.
static func of(map: SeaMap, port: Port, town: PackedVector2Array) -> Slipway:
	var shipyard: int = port.buildings.find(Building.SHIPYARD)
	if shipyard != -1:
		var yard: Vector2 = port.building_places[shipyard]
		var way: Vector2 = map.seaward(yard).normalized()
		return _at(map, yard + way * (Balance.new().building_radius + HALF_LENGTH), way.angle())
	return _beside(map, port.position, town)


func forward() -> Vector2:
	return Vector2.from_angle(heading)


static func _at(map: SeaMap, p_place: Vector2, p_heading: float) -> Slipway:
	var slipway := Slipway.new()
	slipway.place = p_place
	slipway.heading = p_heading
	slipway.height = maxf(
		_highest_ground(map, p_place, slipway.forward()) + 0.1, DECK_HEIGHT
	) + HULL_HEIGHT
	return slipway


## La place la plus basse, devant le port et loin des bâtiments.
static func _beside(map: SeaMap, port: Vector2, town: PackedVector2Array) -> Slipway:
	var way: Vector2 = map.seaward(port).normalized()
	var best: Slipway = null
	var least: float = INF
	for reach: float in REACH:
		for side: float in [-1.0, 1.0]:
			var slipway: Slipway = _at(
				map, port + way * reach + way.orthogonal() * side * ASIDE, way.angle()
			)
			var cost: float = slipway.height + reach * 0.05
			if (slipway.place - port).dot(TOWARDS_CAMERA) < 0.0:
				cost += HIDDEN_COST
			for building: Vector2 in town:
				cost += 10.0 if building.distance_to(slipway.place) < CLEARANCE else 0.0
			if cost < least:
				least = cost
				best = slipway
	return best


static func _highest_ground(map: SeaMap, middle: Vector2, way: Vector2) -> float:
	var highest: float = -INF
	for along: float in [-1.0, 0.0, 1.0]:
		for across: float in [-1.0, 0.0, 1.0]:
			highest = maxf(highest, map.height_at(
				middle + way * along * HALF_LENGTH + way.orthogonal() * across * HALF_WIDTH
			))
	return highest
