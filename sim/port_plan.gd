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
## Du milieu du port à celui de ses murs, quand il devient un Fort : contre son rempart, ou un
## peu plus loin si les ailes manquent de place.
const CITADEL_NEAREST: float = 11.0
const CITADEL_FARTHEST: float = 14.5
const CITADEL_STEP: float = 0.5
## Ses bastions laissent ce passage devant la porte d'une aile.
const CITADEL_PASSAGE: float = 0.3
## Le quai et ses bâtiments s'écartent de cette distance de leur milieu.
const WING_DEPTH: float = 3.4
## Épaisseur de l'enceinte d'un Fort, tours comprises, en mètres des maquettes.
const RAMPART: float = 1.3

var shore: Waterfront
var wings: Dictionary[int, PortWing] = {}

var _port: Vector2
var _citadel: Vector2
var _reserve: PackedVector2Array = []
## Le rectangle autour de `_reserve` : la plupart des places en sont loin.
var _reserve_box: Rect2


static func create(map: SeaMap, port: Vector2) -> PortPlan:
	var plan := PortPlan.new()
	plan._port = port
	plan.shore = Waterfront.create(map, port)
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
	plan._citadel = plan._place_citadel()
	return plan


## Milieu des murs qu'un Fort ajoute au port.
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
	var outline: PackedVector2Array = reserve()
	return _reserve_box.grow(radius).has_point(place) and PortOutline.distance_to(outline, place) < radius


## Le tour de la place gardée pour l'entrepôt, le chantier naval et le Fort, bâtis ou non : tout ce
## que l'enceinte du Fort entourera, murs et tours compris.
func reserve() -> PackedVector2Array:
	if _reserve.is_empty():
		var keep: Vector2 = (_citadel - shore.at(1, 0.0)).rotated(-shore.sea().angle()) / PortWing.METRE
		for wing: PortWing in wings.values():
			var part: PackedVector2Array = PortOutline.enclosure_of(wing, keep)
			_reserve = PortOutline.largest(Geometry2D.merge_polygons(_reserve, part)) if _reserve else part
		_reserve = PortOutline.largest(
			Geometry2D.offset_polygon(_reserve, RAMPART, Geometry2D.JOIN_ROUND)
		)
		for index: int in _reserve.size():
			_reserve[index] = shore.at(1, 0.0) + (_reserve[index] * PortWing.METRE).rotated(shore.sea().angle())
		_reserve_box = Rect2(_reserve[0], Vector2.ZERO)
		for corner: Vector2 in _reserve:
			_reserve_box = _reserve_box.expand(corner)
	return _reserve


## Vrai si un bâtiment de ce rayon, posé là, gênerait cette extension du port.
func hinders(building: int, place: Vector2, radius: float) -> bool:
	if building == Building.FORT:
		return place.distance_to(citadel()) < radius + Balance.FORT_RADIUS
	return Array(wings[building].spine()).any(
		func(point: Vector2) -> bool: return place.distance_to(point) < radius + WING_DEPTH
	)


func _place_citadel() -> Vector2:
	var behind: float = CITADEL_NEAREST
	while behind < CITADEL_FARTHEST and _hinders_a_wing(_port - shore.sea() * behind):
		behind += CITADEL_STEP
	return _port - shore.sea() * behind


func _hinders_a_wing(place: Vector2) -> bool:
	var fort: PackedVector3Array = Doorway.walls_of_fort(place, shore.sea().angle())
	return wings.values().any(func(wing: PortWing) -> bool:
		var before_gate: Vector2 = wing.doors()[0].step_out(RoadGround.THRESHOLD)
		return Array(fort).any(func(wall: Vector3) -> bool:
			return before_gate.distance_to(Vector2(wall.x, wall.y)) < wall.z + CITADEL_PASSAGE
		) or Array(wing.walls()).any(func(wall: Vector3) -> bool:
			return place.distance_to(Vector2(wall.x, wall.y)) < wall.z + Balance.FORT_RADIUS
		)
	)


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
