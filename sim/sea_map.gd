class_name SeaMap
extends RefCounted
## Géographie fixe d'une partie, connue de tous les joueurs dès le départ.
## X va vers l'est, Y vers le sud. Le bord est mène en Europe.

## Distances où l'on cherche la mer autour d'un point de la côte.
const SEA_PROBES: Array[float] = [8.0, 16.0, 24.0]
const PROBE_DIRECTIONS: int = 24

var bounds: Rect2
## Contours des îles et des côtes.
var islands: Array[PackedVector2Array] = []
## Emplacements libres au départ, posés sur la côte.
var port_sites: Array[Vector2] = []
## Faux sur la mer d'essai : le hasard des tempêtes et du vent y fausserait les tests.
var has_weather: bool = false
## De même pour les épaves à explorer.
var has_derelicts: bool = false
## Ports de départ, posés sur la côte, et navires de départ, au large de chacun.
var start_ports: Array[Vector2] = []
var start_positions: Array[Vector2] = []
## Gisements, à l'intérieur des îles.
var deposits: Array[Deposit] = []
## Terrains plats et dégagés, au moins un par île.
var plains: Array[Plain] = []
## Arbres posés un à un sur une carte d'essai. Ceux des îles sont dans `forest`.
var planted: PackedVector2Array = []

## Calculés à la première demande : la carte ne doit plus changer ensuite.
var _reliefs: Array[Relief] = []
var _forest: Forest
var _port_plans: Dictionary[Vector2, PortPlan] = {}
var _farm_yards: Dictionary[Deposit, FarmYard] = {}
## Par gisement, puis par place de port.
var _gate_turns: Dictionary[Deposit, Dictionary] = {}


## Mer sans île, pour jouer une règle sans la géographie.
static func open_sea() -> SeaMap:
	var map := SeaMap.new()
	map.bounds = Rect2(-5000, -5000, 10000, 10000)
	return map


## Remplace Geometry2D.is_point_in_polygon, qui répond parfois « dedans » pour un
## point extérieur quand son rayon passe par un sommet.
static func is_inside(point: Vector2, polygon: PackedVector2Array) -> bool:
	var inside: bool = false
	var previous: Vector2 = polygon[polygon.size() - 1]
	for corner: Vector2 in polygon:
		if (corner.y > point.y) != (previous.y > point.y):
			var ratio: float = (point.y - corner.y) / (previous.y - corner.y)
			if point.x < corner.x + ratio * (previous.x - corner.x):
				inside = not inside
		previous = corner
	return inside


func is_land(point: Vector2) -> bool:
	for island: PackedVector2Array in islands:
		if is_inside(point, island):
			return true
	return false


## Ports de départ et emplacements libres.
func all_ports() -> PackedVector2Array:
	return PackedVector2Array(port_sites + start_ports)


## Le port le plus proche, ou la mer au sud s'il n'y en a pas.
func nearest_port(point: Vector2) -> Vector2:
	var nearest: Vector2 = point + Vector2.DOWN * Relief.PORT_RADIUS
	var least: float = INF
	for port: Vector2 in all_ports():
		if port.distance_to(point) < least:
			least = port.distance_to(point)
			nearest = port
	return nearest


## Un relief par île.
func reliefs() -> Array[Relief]:
	if _reliefs.is_empty():
		for index: int in islands.size():
			_reliefs.append(_raise_island(index))
	return _reliefs


func forest() -> Forest:
	if _forest == null:
		_forest = Forest.new(self)
	return _forest


## Comment ce port s'étendra le long de sa côte.
func port_plan(port: Vector2) -> PortPlan:
	if not _port_plans.has(port):
		_port_plans[port] = PortPlan.create(self, port)
	return _port_plans[port]


## Le plan du port le plus proche. Une mer d'essai ne connaît que les plans déjà demandés.
func port_plan_near(place: Vector2) -> PortPlan:
	if not all_ports().is_empty():
		return port_plan(nearest_port(place))
	var nearest: Vector2 = Vector2.ZERO
	for port: Vector2 in _port_plans:
		if port.distance_squared_to(place) < nearest.distance_squared_to(place):
			nearest = port
	return port_plan(nearest)


## Où se bâtit la maison de cette exploitation.
func farmhouse_place(deposit: Deposit) -> Vector2:
	return farm_yard(deposit).place


## La cour de cette exploitation, contre le gisement.
func farm_yard(deposit: Deposit) -> FarmYard:
	if not _farm_yards.has(deposit):
		_farm_yards[deposit] = Farmhouse.find_yard(self, deposit)
	return _farm_yards[deposit]


## Où se bâtit le moulin de ce champ de nourriture, ou l'indigoterie de cette carrière, à côté
## de la maison.
func mill_place(field: Deposit) -> Vector2:
	return farm_yard(field).mill_place()


## Où se bâtit la boulangerie de ce champ de nourriture, de l'autre côté de la maison.
func bakery_place(field: Deposit) -> Vector2:
	return farm_yard(field).bakery_place()


## De combien tourne l'exploitation que ce port bâtit là, pour lui présenter son ouverture.
func gate_turn(deposit: Deposit, port: Vector2) -> float:
	var turns: Dictionary = _gate_turns.get_or_add(deposit, {})
	if not turns.has(port):
		turns[port] = FarmGate.find_turn(self, deposit, port, farm_yard(deposit).taken_sides())
	return turns[port]


## Hauteur du sol, négative sous la mer.
func height_at(point: Vector2) -> float:
	var height: float = Relief.SEABED
	for relief: Relief in reliefs():
		height = maxf(height, relief.height_at(point))
	return height


## Direction moyenne de l'eau autour d'un point de la côte.
func seaward(point: Vector2) -> Vector2:
	var sum := Vector2.ZERO
	for index: int in PROBE_DIRECTIONS:
		var direction := Vector2.from_angle(TAU * index / PROBE_DIRECTIONS)
		for distance: float in SEA_PROBES:
			if not is_land(point + direction * distance):
				sum += direction
	return sum


## Gisement de cette ressource à portée, ou null.
func deposit_for(center: Vector2, reach: float, goods: int) -> Deposit:
	for deposit: Deposit in deposits_within(center, reach):
		if deposit.goods == goods:
			return deposit
	return null


func deposits_within(center: Vector2, reach: float) -> Array[Deposit]:
	return deposits.filter(
		func(deposit: Deposit) -> bool: return deposit.position.distance_to(center) <= reach
	)


func europe_edge_x() -> float:
	return bounds.end.x


func closest_coast_point(point: Vector2) -> Vector2:
	var closest: Vector2 = point
	var closest_distance: float = INF
	for island: PackedVector2Array in islands:
		for index: int in island.size():
			var candidate: Vector2 = Geometry2D.get_closest_point_to_segment(
				point, island[index], island[(index + 1) % island.size()]
			)
			var distance: float = point.distance_to(candidate)
			if distance < closest_distance:
				closest = candidate
				closest_distance = distance
	return closest


func _raise_island(index: int) -> Relief:
	var outline: PackedVector2Array = islands[index]
	var terraces: PackedVector2Array = []
	var quarries: Array[Deposit] = []
	for deposit: Deposit in deposits:
		if is_inside(deposit.position, outline):
			terraces.append(deposit.position)
			if deposit.rock != Vector2.ZERO:
				quarries.append(deposit)
	return Relief.new(
		outline, index, Relief.sea_around(bounds), terraces,
		plains.filter(func(plain: Plain) -> bool: return is_inside(plain.position, outline)),
		all_ports(), quarries
	)
