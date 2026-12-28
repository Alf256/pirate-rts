class_name ExtensionGround
extends RefCounted
## Où l'on peut poser une extension : dans le cercle de son exploitation, sur un sol libre et
## assez plat, sans que la clôture enferme autre chose. L'hôte et l'écran du joueur appliquent
## la même règle.

## Arbres qui tombent autour d'elle, puis le long de la clôture.
const FELLING_ROOM: float = 1.6
const FENCE_ROOM: float = 0.8
const FENCE_STEP: float = 1.5


## Renvoie "" si la place convient, sinon la raison du refus. `sites` : les travaux du port.
static func rejection_for(
	balance: Balance, map: SeaMap, port: Port, sites: Array[Worksite], domain: FarmDomain,
	spot: ExtensionSpot
) -> String:
	var refusal: String = domain.refusal_of(spot)
	if not refusal.is_empty():
		return refusal
	var room: float = spot.radius()
	if spot.place.distance_to(port.position) < balance.port_radius + room:
		return "Le port occupe cette place"
	var town: PackedVector2Array = []
	for other: Vector2 in port.taken_places(sites):
		if not other.is_equal_approx(domain.home):
			town.append(other)
	for other: Vector2 in town:
		if other.distance_to(spot.place) < balance.building_radius + room:
			return "Un autre bâtiment occupe cette place"
	if map.port_plan(port.position).is_reserved(spot.place, room):
		return "Cette place est gardée pour agrandir le port"
	for deposit: Deposit in map.deposits:
		if deposit.position.is_equal_approx(domain.home):
			continue
		if deposit.position.distance_to(spot.place) < Forest.DEPOSIT_CLEARING + room or (
			map.farm_yard(deposit).distance_to(spot.place) < room
		):
			return "Une autre exploitation occupe cette place"
		town.append(deposit.position)
	for other: ExtensionSpot in _others(port, sites, domain):
		if other.place.distance_to(spot.place) < other.radius() + room:
			return "Une autre extension occupe cette place"
		town.append(other.place)
	refusal = BuildingGround.refusal_of_ground(
		balance, map, Building.HOUSE, spot.place, balance.sawmill_yard_steepest_ground
	)
	if not refusal.is_empty() or not domain.is_fenced():
		return refusal
	var fence: PackedVector2Array = domain.outline(spot)
	var reserve: PackedVector2Array = map.port_plan(port.position).reserve()
	if _overlaps(fence, reserve) and not _overlaps(domain.outline(), reserve):
		return "Cette place est gardée pour agrandir le port"
	town.append(port.position)
	for other: Vector2 in town:
		if FarmDomain.encloses(fence, other):
			return "La clôture enfermerait autre chose"
	return ""


static func _overlaps(one: PackedVector2Array, other: PackedVector2Array) -> bool:
	return not Geometry2D.intersect_polygons(one, other).is_empty()


## Arbres que cette extension fait tomber, sur elle et le long de la clôture.
static func trees_on(
	map: SeaMap, felled: Dictionary[int, bool], domain: FarmDomain, spot: ExtensionSpot
) -> PackedInt32Array:
	var cleared: Dictionary[int, bool] = {}
	for tree: int in map.forest().near(spot.place, spot.radius() + FELLING_ROOM):
		cleared[tree] = true
	if domain.is_fenced():
		var fence: PackedVector2Array = domain.outline(spot)
		for index: int in fence.size():
			var from: Vector2 = fence[index]
			var to: Vector2 = fence[(index + 1) % fence.size()]
			var steps: int = ceili(from.distance_to(to) / FENCE_STEP)
			for step: int in steps:
				for tree: int in map.forest().near(from.lerp(to, float(step) / steps), FENCE_ROOM):
					cleared[tree] = true
	var standing: PackedInt32Array = []
	for tree: int in cleared:
		if not felled.has(tree):
			standing.append(tree)
	return standing


## Celles des autres exploitations de ce port.
static func _others(
	port: Port, sites: Array[Worksite], domain: FarmDomain
) -> Array[ExtensionSpot]:
	var others: Array[ExtensionSpot] = []
	for spot: ExtensionSpot in port.extension_spots:
		if not spot.is_at(domain.home):
			others.append(spot)
	for site: Worksite in sites:
		if site.spot != null and not site.spot.is_at(domain.home):
			others.append(site.spot)
	return others
