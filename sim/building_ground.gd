class_name BuildingGround
extends RefCounted
## Où l'on peut bâtir : près du port, sur un sol plat, là où les arbres sont
## abattus. L'hôte et l'écran du joueur appliquent la même règle.

## Points vérifiés au bord d'un bâtiment, et directions où chercher la mer.
const EDGES: int = 8


## Renvoie "" si la place convient, sinon la raison du refus. `felled` : arbres déjà
## abattus. `taken` : bâtiments et chantiers.
static func rejection_for(
	balance: Balance, map: SeaMap, felled: Dictionary[int, bool], port: Vector2,
	taken: PackedVector2Array, building: int, place: Vector2
) -> String:
	var distance: float = place.distance_to(port)
	if distance > balance.building_reach(building):
		return "C'est trop loin du port"
	if distance < balance.port_radius:
		return "Le port occupe cette place"
	for other: Vector2 in taken:
		if other.distance_to(place) < balance.building_radius * 2.0:
			return "Un autre bâtiment occupe cette place"
	if not PortExtension.is_extension(building):
		for reserved: Vector2 in PortExtension.reserved_places(map, port):
			if reserved.distance_to(place) < balance.building_radius * 2.0:
				return "Cette place est gardée pour agrandir le port"
	for deposit: Deposit in map.deposits:
		if deposit.position.distance_to(place) < Forest.DEPOSIT_CLEARING:
			return "Une ressource occupe cette place"
		if map.farmhouse_place(deposit).distance_to(place) < balance.building_radius * 2.0:
			return "Cette place est gardée pour la maison d'une exploitation"
	var refusal: String = refusal_of_ground(balance, map, building, place)
	if not refusal.is_empty():
		return refusal
	var standing: int = trees_on(balance, map, felled, place)
	if standing > 0:
		return "Il reste %d arbre%s à abattre ici" % [standing, "s" if standing > 1 else ""]
	if building == Building.SAWMILL and (
		Sawmill.trees_around(balance, map, felled, place).size() < balance.trees_per_load
	):
		return Sawmill.NO_TREES
	return ""


## Arbres encore debout à cette place.
static func trees_on(
	balance: Balance, map: SeaMap, felled: Dictionary[int, bool], place: Vector2
) -> int:
	var standing: int = 0
	for tree: int in map.forest().near(place, balance.building_radius):
		standing += int(not felled.has(tree))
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
	if lowest < balance.building_lowest_ground:
		return "Il faut bâtir sur la terre ferme"
	if highest - lowest > balance.building_steepest_ground:
		return "Le sol est trop en pente"
	if not is_by_the_sea:
		if building == Building.SHIPYARD:
			return "Un chantier naval se bâtit au bord de l'eau"
		if Building.is_lighthouse(building):
			return "Un phare se bâtit au bord de l'eau"
	return ""
