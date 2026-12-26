class_name PortExtension
extends RefCounted
## Ce qui s'accole à un port au lieu de se poser en ville. Chaque extension a son côté du
## port. Sa place dépend seulement de la côte : la même chez tous les joueurs, elle reste
## libre jusqu'aux travaux.

enum Side {
	## Derrière le port, vers les terres.
	INLAND,
	## Sur la côte, une cale dans l'eau.
	SHORE,
	## Sur la côte, de l'autre côté du port.
	HEADLAND,
}

## Pour ajouter une extension : une ligne ici, et un côté qui lui est propre.
const SIDES: Dictionary[int, int] = {
	Building.WAREHOUSE: Side.INLAND,
	Building.SHIPYARD: Side.SHORE,
	Building.FORT: Side.HEADLAND,
}

## Directions et distances essayées autour du port.
const TURN_STEP: float = PI / 36.0
const NEAREST: float = 13.0
const FARTHEST: float = 20.0
const DISTANCE_STEP: float = 0.5
## Écart permis avec la meilleure direction : dos à la mer, ou le long de la côte.
const INLAND_SPREAD: float = PI * 0.4
const COAST_SPREAD: float = PI * 0.3
## Passage laissé entre deux extensions.
const ROOM_BETWEEN: float = 2.0
## Ce que coûte un radian d'écart avec la meilleure direction, en unités de distance.
const TURN_COST: float = 4.0
## Au-delà de sa cale, un chantier naval a cette longueur d'eau libre.
const LAUNCH_RUN: float = 22.0
const LAUNCH_STEP: float = 2.0
## Place d'un camp d'essai, sur une mer sans île.
const OPEN_SEA_ANGLES: Dictionary[int, float] = {
	Side.INLAND: PI, Side.SHORE: PI / 2.0, Side.HEADLAND: -PI / 2.0,
}


class Site:
	extends RefCounted
	var place: Vector2
	## INF si rien ne convient.
	var cost: float = INF


static func is_extension(building: int) -> bool:
	return SIDES.has(building)


## Où ce port reçoit cette extension.
static func place_of(map: SeaMap, port: Vector2, building: int) -> Vector2:
	return map.extension_places(port)[SIDES[building]]


## Le port auquel tient l'extension posée ici.
static func port_beside(map: SeaMap, place: Vector2) -> Vector2:
	var nearest: Vector2 = Vector2.ZERO
	for port: Vector2 in map.all_ports():
		if port.distance_squared_to(place) < nearest.distance_squared_to(place):
			nearest = port
	return nearest


## Places que ce port garde libres.
static func reserved_places(map: SeaMap, port: Vector2) -> PackedVector2Array:
	var places: PackedVector2Array = []
	for building: int in SIDES:
		places.append(place_of(map, port, building))
	return places


## Une place par côté, dans l'ordre de `Side`. `SeaMap.extension_places` retient la réponse.
static func find_places(map: SeaMap, port: Vector2) -> PackedVector2Array:
	if map.islands.is_empty():
		var places: PackedVector2Array = []
		for side: int in Side.values():
			places.append(port + Vector2.from_angle(OPEN_SEA_ANGLES[side]) * NEAREST)
		return places
	var sea: float = map.seaward(port).angle()
	# Le chantier naval prend le côté de la côte qui lui va le mieux.
	var shipyard: Site = _shore_site(map, port, sea, 1.0)
	var other: Site = _shore_site(map, port, sea, -1.0)
	var way: float = -1.0
	if other.cost < shipyard.cost:
		shipyard = other
		way = 1.0
	var headland: Site = _best_site(
		map, port, Building.WAREHOUSE, sea + way * PI / 2.0, COAST_SPREAD, [shipyard.place]
	)
	var inland: Site = _best_site(
		map, port, Building.WAREHOUSE, sea + PI, INLAND_SPREAD, [shipyard.place, headland.place]
	)
	return [inland.place, shipyard.place, headland.place]


## Vrai si un navire quitte cette cale sans toucher terre.
static func has_launch_run(map: SeaMap, place: Vector2, radius: float) -> bool:
	var sea: Vector2 = map.seaward(place).normalized()
	var distance: float = radius + LAUNCH_STEP * 2.0
	while distance <= radius + LAUNCH_RUN:
		if map.is_land(place + sea * distance) or map.height_at(place + sea * distance) >= 0.0:
			return false
		distance += LAUNCH_STEP
	return true


static func _shore_site(map: SeaMap, port: Vector2, sea: float, way: float) -> Site:
	return _best_site(map, port, Building.SHIPYARD, sea + way * PI / 2.0, COAST_SPREAD, [])


## Meilleure place autour de la direction `wanted`, à l'écart de celles de `taken`.
static func _best_site(
	map: SeaMap, port: Vector2, building: int, wanted: float, spread: float,
	taken: PackedVector2Array
) -> Site:
	var balance := Balance.new()
	var best := Site.new()
	best.place = port + Vector2.from_angle(wanted) * NEAREST
	for turn: int in range(-floori(spread / TURN_STEP), floori(spread / TURN_STEP) + 1):
		for ring: int in roundi((FARTHEST - NEAREST) / DISTANCE_STEP) + 1:
			var distance: float = NEAREST + ring * DISTANCE_STEP
			var cost: float = distance + absf(turn * TURN_STEP) * TURN_COST
			var place: Vector2 = port + Vector2.from_angle(wanted + turn * TURN_STEP) * distance
			if cost < best.cost and _is_sound(map, balance, building, place, taken):
				best.place = place
				best.cost = cost
	return best


static func _is_sound(
	map: SeaMap, balance: Balance, building: int, place: Vector2, taken: PackedVector2Array
) -> bool:
	for other: Vector2 in taken:
		if other.distance_to(place) < balance.building_radius * 2.0 + ROOM_BETWEEN:
			return false
	for deposit: Deposit in map.deposits:
		if deposit.position.distance_to(place) < Forest.DEPOSIT_CLEARING:
			return false
	return (
		BuildingGround.refusal_of_ground(balance, map, building, place).is_empty()
		and (building != Building.SHIPYARD or has_launch_run(map, place, balance.building_radius))
	)
