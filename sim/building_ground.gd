class_name BuildingGround
extends RefCounted
## Où l'on peut bâtir : près du port, sur un sol plat. L'hôte et l'écran du joueur
## appliquent la même règle. Les arbres à cette place tombent au début des travaux.

## Points vérifiés au bord d'un bâtiment, et directions où chercher la mer.
const EDGES: int = 8


## Renvoie "" si la place convient, sinon la raison du refus. `felled` : arbres déjà
## abattus. `taken` : bâtiments et chantiers.
static func rejection_for(
	balance: Balance, map: SeaMap, felled: Dictionary[int, bool], port: Vector2,
	taken: PackedVector2Array, building: int, place: Vector2
) -> String:
	# Une aile du port a sa place, toujours bonne.
	if PortExtension.is_extension(building):
		return ""
	var distance: float = place.distance_to(port)
	var zone: Vector3 = zone_of(balance, map, port, building)
	if place.distance_to(Vector2(zone.x, zone.y)) > zone.z:
		return "C'est trop loin du port"
	if distance < balance.port_radius:
		return "Le port occupe cette place"
	for other: Vector2 in taken:
		if other.distance_to(place) < balance.building_radius * 2.0:
			return "Un autre bâtiment occupe cette place"
	if map.port_plan(port).is_reserved(place, balance.building_radius):
		return "Cette place est gardée pour agrandir le port"
	for deposit: Deposit in map.deposits:
		if deposit.position.distance_to(place) < Forest.DEPOSIT_CLEARING:
			return "Une ressource occupe cette place"
		if map.farm_yard(deposit).distance_to(place) < balance.building_radius:
			return "Cette place est gardée pour la maison d'une exploitation"
	var refusal: String = refusal_of_ground(balance, map, building, place)
	if not refusal.is_empty():
		return refusal
	if building == Building.SAWMILL and (
		Sawmill.trees_around(balance, map, felled, place).size() < balance.trees_per_load
	):
		return Sawmill.NO_TREES
	return ""


## Où ce port peut poser ce bâtiment : le milieu du cercle, x et y, puis son rayon. La zone
## s'étend surtout vers les terres ; celle d'un phare ou d'une cabane de pêcheur suit la
## côte, autour du port.
static func zone_of(balance: Balance, map: SeaMap, port: Vector2, building: int) -> Vector3:
	if Building.is_coastal(building):
		return Vector3(port.x, port.y, balance.coastal_reach)
	var center: Vector2 = port - map.port_plan(port).shore.sea() * balance.building_inland
	return Vector3(center.x, center.y, balance.building_range)


## Arbres que ce bâtiment fait tomber à cette place.
static func trees_on(
	balance: Balance, map: SeaMap, felled: Dictionary[int, bool], building: int, place: Vector2
) -> PackedInt32Array:
	var standing: PackedInt32Array = []
	var cleared: PackedVector2Array = [place]
	if building == Building.FISHING_HUT:
		# Les palmiers de la plage tombent aussi le long du ponton.
		cleared.append(place + Vector2.from_angle(
			Doorway.heading_of(map, building, place)
		) * balance.fishing_shore_range)
	for center: Vector2 in cleared:
		for tree: int in map.forest().near(center, balance.felling_radius_of(building)):
			if not felled.has(tree) and not standing.has(tree):
				standing.append(tree)
	return standing


## Ce que le relief empêche. Sans île, la carte d'essai n'en a pas.
static func refusal_of_ground(
	balance: Balance, map: SeaMap, building: int, place: Vector2
) -> String:
	if map.islands.is_empty():
		return ""
	var lowest: float = map.height_at(place)
	var highest: float = lowest
	var is_by_the_sea: bool = false
	for index: int in EDGES:
		var direction := Vector2.from_angle(TAU * index / EDGES)
		var height: float = map.height_at(place + direction * balance.building_radius)
		lowest = minf(lowest, height)
		highest = maxf(highest, height)
		if map.height_at(place + direction * balance.shipyard_shore_range) < 0.0:
			is_by_the_sea = true
	# Une cabane de pêcheur avance sur l'eau : seul son milieu est à terre.
	var is_on_piles: bool = building == Building.FISHING_HUT
	if (
		map.height_at(place) < balance.building_lowest_ground
		or lowest < (balance.fishing_lowest_ground if is_on_piles else balance.building_lowest_ground)
	):
		return "Il faut bâtir sur la terre ferme"
	if highest - lowest > balance.building_steepest_ground:
		return "Le sol est trop en pente"
	if is_on_piles:
		# Son ponton part droit devant elle : c'est là qu'il faut de l'eau.
		var ahead := Vector2.from_angle(Doorway.heading_of(map, building, place))
		is_by_the_sea = map.height_at(place + ahead * balance.fishing_shore_range) < 0.0
	if Building.is_coastal(building) and not is_by_the_sea:
		return "%s se bâtit au bord de l'eau" % (
			"Un phare" if Building.is_lighthouse(building) else "Une cabane de pêcheur"
		)
	return ""
