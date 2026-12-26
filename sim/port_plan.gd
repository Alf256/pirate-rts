class_name PortPlan
extends RefCounted
## Plan d'un port, qui n'appartient qu'à lui : la forme de son rivage, le côté de chaque aile
## et la place de ses bâtiments. Il se déduit de la carte, sans hasard.

## Au bout de sa cale, un chantier naval cherche cette longueur d'eau libre.
const LAUNCH_RUN: float = 22.0
const LAUNCH_STEP: float = 2.0
## Une cale qui a cette longueur en convient une autre : le plan peut alors varier.
const LAUNCH_ENOUGH: float = 16.0
## Du milieu du chantier naval au bout de sa cale.
const LAUNCH_START: float = 7.4
## Du port au milieu du Fort, derrière les deux ailes : le plus loin possible, tant que le
## sol reste assez plat.
const CITADEL_FARTHEST: float = 16.5
const CITADEL_NEAREST: float = 14.5
const CITADEL_STEP: float = 0.5
## Différence de hauteur permise sous ses bastions : les travaux aplanissent le reste.
const CITADEL_SLOPE: float = 2.6
## Le quai et ses bâtiments s'écartent de cette distance de leur milieu.
const WING_DEPTH: float = 3.4

var shore: Waterfront
var wings: Dictionary[int, PortWing] = {}

var _port: Vector2
var _citadel: Vector2


static func create(map: SeaMap, port: Vector2) -> PortPlan:
	var plan := PortPlan.new()
	plan._port = port
	plan.shore = Waterfront.create(map, port)
	plan._citadel = _citadel_behind(map, port, plan.shore.sea())
	var random := RandomNumberGenerator.new()
	random.seed = int(port.x) * 73856093 ^ int(port.y) * 19349663
	var yard: PortWing = plan._best_shipyard(map, random)
	plan.wings[Building.SHIPYARD] = yard
	var orders: Array = PortWing.ORDERS[Building.WAREHOUSE]
	plan.wings[Building.WAREHOUSE] = PortWing.create(
		plan.shore, Building.WAREHOUSE, -yard.side, orders[random.randi() % orders.size()] as Array,
		random.randf_range(PortWing.SHORTEST, PortWing.LONGEST), random.randf()
	)
	for wing: PortWing in plan.wings.values():
		wing.face = random.randi() % PortWing.FACES
	# Deux fois la même placette ferait un port moins vivant.
	if yard.face == plan.wings[Building.WAREHOUSE].face:
		yard.face = (yard.face + 1) % PortWing.FACES
	return plan


## Où se bâtit le Fort.
func citadel() -> Vector2:
	return _citadel


## Hauteur où aplanir un bâtiment à cette place : tout le sol du Fort est à celle de son milieu.
func level_at(map: SeaMap, place: Vector2) -> float:
	var is_fort: bool = place.distance_to(_citadel) < Balance.FORT_RADIUS + 0.1
	return map.height_at(_citadel if is_fort else place)


## Points sous le Fort : son milieu, puis ses quatre bastions.
func citadel_ground() -> PackedVector2Array:
	var points: PackedVector2Array = [_citadel]
	for corner: int in 4:
		points.append(_citadel + shore.sea().rotated(PI / 4.0 + corner * PI / 2.0) * Balance.FORT_RADIUS)
	return points


## Vrai si un bâtiment de ce rayon, posé là, gênerait une aile, bâtie ou non.
func is_reserved(place: Vector2, radius: float) -> bool:
	if place.distance_to(citadel()) < radius + Balance.FORT_RADIUS:
		return true
	for wing: PortWing in wings.values():
		for point: Vector2 in wing.spine():
			if place.distance_to(point) < radius + WING_DEPTH:
				return true
	return false


static func _citadel_behind(map: SeaMap, port: Vector2, sea: Vector2) -> Vector2:
	var behind: float = CITADEL_FARTHEST
	while behind > CITADEL_NEAREST and _slope(map, port - sea * behind) > CITADEL_SLOPE:
		behind -= CITADEL_STEP
	return port - sea * behind


static func _slope(map: SeaMap, place: Vector2) -> float:
	var heights: Array[float] = []
	for corner: int in 8:
		heights.append(map.height_at(
			place + Vector2.from_angle(TAU * corner / 8.0) * Balance.FORT_RADIUS
		))
	return (heights.max() as float) - (heights.min() as float)


## Longueur d'eau libre au bout de la cale de ce chantier naval, `LAUNCH_RUN` au plus.
static func launch_run(map: SeaMap, yard: PortWing) -> float:
	var run: float = 0.0
	while run < LAUNCH_RUN:
		var point: Vector2 = yard.heart() + yard.heading() * (LAUNCH_START + run)
		if map.is_land(point) or (not map.islands.is_empty() and map.height_at(point) >= 0.0):
			break
		run += LAUNCH_STEP
	return run


## Le chantier naval prend le côté et l'ordre d'où un navire part bien. Entre plusieurs qui
## conviennent, la place du port décide.
func _best_shipyard(map: SeaMap, random: RandomNumberGenerator) -> PortWing:
	var wharf: float = random.randf_range(PortWing.SHORTEST, PortWing.LONGEST)
	var slide: float = random.randf()
	var good: Array[PortWing] = []
	var best: PortWing = null
	for side: int in [1, -1]:
		for rows: Array in PortWing.ORDERS[Building.SHIPYARD]:
			var yard: PortWing = PortWing.create(
				shore, Building.SHIPYARD, side, rows, wharf, slide
			)
			var run: float = launch_run(map, yard)
			if run >= LAUNCH_ENOUGH:
				good.append(yard)
			if best == null or run > launch_run(map, best):
				best = yard
	return best if good.is_empty() else good[random.randi() % good.size()]
