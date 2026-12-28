class_name FarmDomain
extends RefCounted
## Le domaine d'une exploitation : son ouvrage, sa maison et les extensions que le joueur a
## posées autour, bâties ou en chantier. Une seule clôture en fait le tour.

## Ce que chaque extension occupe, du milieu à son bord.
const RADII: Dictionary[int, float] = {
	FarmExtension.MILL: 3.2, FarmExtension.BAKERY: 3.2, FarmExtension.INDIGO_WORKS: 3.4,
	FarmExtension.RESERVE: 1.8, FarmExtension.WATER_SAW: 2.8, FarmExtension.NURSERY: 2.8,
	FarmExtension.SCHOOL: 3.4, FarmExtension.CARPENTRY: 3.4,
	FarmExtension.RUNNERS: 3.4,
}
## Entre une extension et la clôture.
const MARGIN: float = 0.7
const SIDES: int = 8
## La halle d'une scierie, de sa façade à son arrière, et sa clôture de chaque côté.
const HALL_FRONT: float = 3.35
const HALL_BACK: float = -5.4
const HALL_FENCE: float = 3.5
## Ce que ses murs prennent de chaque côté.
const HALL_SIDE: float = 1.5
## Du milieu d'une cabane de pêcheur au bord de ce qu'elle prend.
const HUT_RADIUS: float = 3.0
## Du milieu d'une maison d'exploitation à son mur.
const HOUSE_RADIUS: float = 3.0
## Une extension posée sans choisir : la réserve contre la maison, derrière la halle ou à côté de
## la cabane.
const RESERVE_ASIDE: float = 4.9
const RESERVE_BEHIND: float = 7.4
## De la maison d'un camp de trappeurs à ses coureurs des bois, à l'opposé de la réserve.
const RUNNERS_ASIDE: float = 6.6
## Entre la charpenterie fine et la réserve : leurs deux rayons, et un peu d'air.
const CARPENTRY_ASIDE: float = 5.4

## Milieu du gisement, de la scierie ou de la cabane de pêcheur.
var home: Vector2
## Les extensions, bâties ou en chantier.
var spots: Array[ExtensionSpot] = []
## Jusqu'où, du domaine sans extension au bord d'une extension, le joueur peut en poser.
var _reach: float
## Ce qu'occupent déjà l'ouvrage et sa maison : des quadrilatères, chacun dans l'ordre.
var _grounds: Array[PackedVector2Array] = []
var _doors: Array[Doorway] = []
var _yard: FarmYard
var _building: int = Building.NONE
var _heading: float = 0.0


## `sites` : les travaux de ce port.
static func of_farm(
	balance: Balance, map: SeaMap, port: Port, sites: Array[Worksite], deposit: Deposit
) -> FarmDomain:
	var domain: FarmDomain = of_yard(
		deposit.position, map.farm_yard(deposit),
		map.gate_turn(deposit, port.position), deposit.rock != Vector2.ZERO
	)
	domain._note_spots(port, sites, deposit.goods, -1)
	domain._doors = [Doorway.of_deposit(map, deposit, port.position)[0]]
	domain._reach = balance.extension_reach
	return domain


## Sans port ni extension : un gisement tourné de `turn`, et sa cour.
static func of_yard(place: Vector2, yard: FarmYard, turn: float, is_rock: bool) -> FarmDomain:
	var domain := FarmDomain.new()
	domain.home = place
	domain._yard = yard
	domain._grounds.append(
		_quad(place, Vector2.ONE * Farmhouse.ROCK_SIDE, yard.outward.angle()) if is_rock
		else _quad(place, FarmGate.FENCE, turn)
	)
	domain._grounds.append(_quad(
		yard.place, Vector2(FarmYard.DEPTH, yard.width) / 2.0, yard.outward.angle()
	))
	return domain


## De même pour la scierie ou la cabane de pêcheur de ce rang.
static func of_building(
	balance: Balance, map: SeaMap, port: Port, sites: Array[Worksite], index: int
) -> FarmDomain:
	var domain := FarmDomain.new()
	domain.home = port.building_places[index]
	domain._building = port.buildings[index]
	domain._heading = Doorway.heading_of(
		map, domain._building, domain.home, port.building_turns[index]
	)
	domain._note_spots(port, sites, Building.HARVESTS[domain._building], index)
	domain._doors = [Doorway.of_building(map, port, index, balance)[0]]
	if domain._building == Building.SAWMILL:
		domain._grounds.append(_quad(
			domain.home + Vector2.from_angle(domain._heading) * (HALL_FRONT + HALL_BACK) / 2.0,
			Vector2((HALL_FRONT - HALL_BACK) / 2.0, HALL_FENCE), domain._heading
		))
	domain._reach = balance.extension_reach
	return domain


## Les domaines de ce port qui ont au moins une extension, bâtie ou en chantier.
static func extended_in(
	balance: Balance, map: SeaMap, port: Port, sites: Array[Worksite]
) -> Array[FarmDomain]:
	var found: Array[FarmDomain] = []
	for goods: int in port.opened:
		var deposit: Deposit = map.deposit_for(port.position, balance.harvest_range, goods)
		if deposit != null:
			found.append(of_farm(balance, map, port, sites, deposit))
	for index: int in port.buildings.size():
		if Building.is_exploitation(port.buildings[index]):
			found.append(of_building(balance, map, port, sites, index))
	return found.filter(func(domain: FarmDomain) -> bool: return not domain.spots.is_empty())


## `goods` et `index` : comme dans `FarmExtension.level_of`.
func _note_spots(port: Port, sites: Array[Worksite], goods: int, index: int) -> void:
	for spot: ExtensionSpot in port.extension_spots:
		if spot.is_at(home):
			spots.append(spot)
	for site: Worksite in sites:
		if site.spot != null and site.spot.is_at(home) and spot_of(site.spot.extension) == null:
			spots.append(site.spot)
	for extension: int in FarmExtension.NAMES:
		if FarmExtension.level_of(port, extension, goods, index) > 0:
			settle(extension)
	for site: Worksite in sites:
		if site.spot == null and site.extension != FarmExtension.NONE and (
			site.goods == goods if index < 0 else site.place.is_equal_approx(home)
		):
			settle(site.extension)


func spot_of(extension: int) -> ExtensionSpot:
	for spot: ExtensionSpot in spots:
		if spot.extension == extension:
			return spot
	return null


## Une extension dont personne n'a choisi la place est à sa place habituelle.
func settle(extension: int) -> ExtensionSpot:
	if not has(extension):
		spots.append(ExtensionSpot.create(extension, home, usual_place(extension)))
	return spot_of(extension)


## Par où sa charrette entre : un pas dehors, puis un dedans.
func ways() -> Array[PackedVector2Array]:
	var found: Array[PackedVector2Array] = []
	for door: Doorway in _doors:
		found.append(PackedVector2Array([door.step_out(0.5), door.step_out(-FarmGate.ROOM * 2.0)]))
	return found


## La cour de sa maison est-elle libre de toute extension ?
func is_yard_clear() -> bool:
	return spots.all(func(spot: ExtensionSpot) -> bool:
		return distance_to(_grounds[1], spot.place) >= spot.radius()
	)


func has(extension: int) -> bool:
	return spot_of(extension) != null


## Où va une extension que le joueur n'a pas placée lui-même.
func usual_place(extension: int) -> Vector2:
	if _yard != null:
		match extension:
			FarmExtension.RESERVE:
				var side: int = -_yard.mill_side if _yard.mill_side != 0 else 1
				return _yard.place + _yard.outward.orthogonal() * side * RESERVE_ASIDE
			FarmExtension.BAKERY:
				return _yard.bakery_place()
			FarmExtension.RUNNERS:
				return _yard.place - _yard.outward.orthogonal() * RUNNERS_ASIDE
		return _yard.mill_place()
	match extension:
		FarmExtension.WATER_SAW:
			return SawmillYard.sides(home, _heading)[0]
		FarmExtension.NURSERY:
			return SawmillYard.sides(home, _heading)[1]
		# Derrière la scierie, à côté de sa réserve sans la toucher.
		FarmExtension.CARPENTRY:
			return (
				home + Vector2.from_angle(_heading + PI) * RESERVE_BEHIND
				+ Vector2.from_angle(_heading + PI / 2.0) * CARPENTRY_ASIDE
			)
	# L'école des mousses va de l'autre côté de la cabane que sa réserve.
	if extension == FarmExtension.SCHOOL:
		return home + Vector2.from_angle(_heading - PI / 2.0) * RESERVE_BEHIND
	# Une cabane de pêcheur s'ouvre vers les terres.
	var away: float = PI if _building == Building.SAWMILL else PI / 2.0
	return home + Vector2.from_angle(_heading + away) * RESERVE_BEHIND


## Une cabane de pêcheur n'a pas de clôture.
func is_fenced() -> bool:
	return _building != Building.FISHING_HUT


## Le tracé de sa clôture, sans revenir au premier point. `more` : une extension en plus.
func outline(more: ExtensionSpot = null) -> PackedVector2Array:
	var corners: PackedVector2Array = []
	for ground: PackedVector2Array in _grounds_with(more):
		corners.append_array(ground)
	if _building == Building.FISHING_HUT:
		corners.append_array(_ring(home, HUT_RADIUS))
	for spot: ExtensionSpot in spots:
		corners.append_array(_ring(spot.place, spot.radius() + MARGIN))
	if more != null:
		corners.append_array(_ring(more.place, more.radius() + MARGIN))
	var hull: PackedVector2Array = Geometry2D.convex_hull(corners)
	hull.resize(hull.size() - 1)
	return hull


## Ce point est-il dans cette clôture ? Elle n'a pas de creux : il est du même côté de chaque
## travée. `Geometry2D.is_point_in_polygon` se trompe quand sa droite passe par un angle.
static func encloses(fence: PackedVector2Array, point: Vector2) -> bool:
	var way: float = 0.0
	for index: int in fence.size():
		var side: float = (fence[(index + 1) % fence.size()] - fence[index]).cross(
			point - fence[index]
		)
		if side * way < 0.0:
			return false
		if side != 0.0:
			way = side
	return true


## Ce qu'une route contourne, en plus de la maison et de l'ouvrage : x et y, puis le rayon.
func walls() -> PackedVector3Array:
	var found: PackedVector3Array = []
	for spot: ExtensionSpot in spots:
		found.append(Vector3(spot.place.x, spot.place.y, spot.radius() * Doorway.WALL))
	return found


## Ce que l'on travaille ou bâtit d'un seul tenant, et qu'un chemin contourne : l'ouvrage ou la
## halle, puis le blé du moulin. `more` : une extension en plus.
func worked_grounds(more: ExtensionSpot = null) -> Array[PackedVector2Array]:
	var found: Array[PackedVector2Array] = []
	if _yard != null:
		found.append(_grounds[0])
		found.append_array(_grounds_with(more).slice(_grounds.size()))
	elif _building == Building.SAWMILL:
		found.append(_hall())
	return found


## Le passage entre le premier champ et le blé du moulin, de la cour vers le fond, ou rien.
## `more` : une extension en plus.
func field_seam(more: ExtensionSpot = null) -> PackedVector2Array:
	if _grounds_with(more).size() == _grounds.size():
		return []
	var middle: Vector2 = (home + _yard.wheat_place()) / 2.0
	return [
		middle + _yard.outward * _yard.field_reach, middle - _yard.outward * _yard.field_reach
	]


## La porte où arrive sa route.
func entrance() -> Doorway:
	return _doors[0]


## Cette place est-elle dans la zone qui longe le domaine ? Les autres extensions ne l'allongent
## pas ; la place du blé, si.
func reaches(spot: ExtensionSpot) -> bool:
	var gap: float = home.distance_to(spot.place) - HUT_RADIUS if _grounds.is_empty() else INF
	for ground: PackedVector2Array in _grounds:
		gap = minf(gap, distance_to(ground, spot.place))
	if _yard != null and _yard.has_wheat:
		gap = minf(gap, distance_to(_wheat(), spot.place))
	return gap <= _reach + spot.radius()


## Ce qui occupe déjà cette place dans le domaine, ou "".
func refusal_of(spot: ExtensionSpot) -> String:
	if not reaches(spot):
		return "C'est trop loin de l'exploitation"
	var room: float = spot.radius()
	for other: ExtensionSpot in spots:
		if other.extension != spot.extension and (
			other.place.distance_to(spot.place) < room + other.radius()
		):
			return "Une autre extension occupe cette place"
	if _yard != null:
		if _yard.place.distance_to(spot.place) < room + HOUSE_RADIUS:
			return "La maison occupe cette place"
		if distance_to(_grounds[0], spot.place) < room:
			return "L'exploitation occupe cette place"
		if _yard.has_wheat and distance_to(_wheat(), spot.place) < room:
			return "Le blé du moulin pousse à cette place"
	elif _building == Building.SAWMILL:
		if distance_to(_hall(), spot.place) < room:
			return "La scierie occupe cette place"
	elif home.distance_to(spot.place) < room + HUT_RADIUS:
		return "La cabane occupe cette place"
	for door: Doorway in _doors:
		var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(
			spot.place, door.place, door.step_out(FarmGate.APPROACH)
		)
		if nearest.distance_to(spot.place) < room + FarmGate.ROOM:
			return "Il faut laisser passer la charrette"
	return ""


func _grounds_with(more: ExtensionSpot) -> Array[PackedVector2Array]:
	var has_mill: bool = has(FarmExtension.MILL) or (
		more != null and more.extension == FarmExtension.MILL
	)
	if not has_mill or _yard == null or not _yard.has_wheat:
		return _grounds
	return _grounds + ([_wheat()] as Array[PackedVector2Array])


func _hall() -> PackedVector2Array:
	return _quad(
		home + Vector2.from_angle(_heading) * (HALL_FRONT + HALL_BACK) / 2.0,
		Vector2((HALL_FRONT - HALL_BACK) / 2.0, HALL_SIDE), _heading
	)


func _wheat() -> PackedVector2Array:
	return _quad(_yard.wheat_place(), _yard.wheat_size() / 2.0, _yard.outward.angle())


static func _quad(center: Vector2, half: Vector2, angle: float) -> PackedVector2Array:
	var corners: PackedVector2Array = []
	for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
		corners.append(center + (corner * half).rotated(angle))
	return corners


static func _ring(center: Vector2, reach: float) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for side: int in SIDES:
		points.append(center + Vector2.from_angle(TAU * side / SIDES) * reach)
	return points


## De ce point à ce terrain, 0 à l'intérieur.
static func distance_to(ground: PackedVector2Array, point: Vector2) -> float:
	if encloses(ground, point):
		return 0.0
	var least: float = INF
	for index: int in ground.size():
		least = minf(least, point.distance_to(Geometry2D.get_closest_point_to_segment(
			point, ground[index], ground[(index + 1) % ground.size()]
		)))
	return least
