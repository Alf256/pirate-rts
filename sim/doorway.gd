class_name Doorway
extends RefCounted
## Porte d'un bâtiment, d'un port ou d'une exploitation : là où sa route s'arrête, et la
## direction par laquelle on en sort.

## Façade d'un bâtiment que personne n'a tourné : vers le joueur, comme son modèle.
const FRONT: float = 0.6
## Un mur occupe cette part du rayon : une ruelle passe entre deux bâtiments voisins.
const WALL: float = 0.75
## De même pour le port, dont le quai est plus étroit que la place qu'il réserve.
const QUAY: float = 0.6
## Place de la porte dans le rempart d'un port, à droite de son milieu pour qui regarde la
## mer : `GATE` dans tools/models/ports.js, à la taille du jeu.
const PORT_GATE: float = -1.75 * PortWing.METRE
## Du milieu d'un Fort à celui de ses bastions, qui dépassent de ses murs.
const BASTION: float = 6.0
const BASTION_RADIUS: float = 2.0
## Du milieu d'une exploitation à son entrée.
const FARM_WALL: float = 6.0
## La scie à eau et la pépinière d'une scierie, de chaque côté de sa cour : leur distance à son
## milieu et leur rayon. Les routes leur laissent la place, bâties ou non.
const SAWMILL_ASIDE: float = 3.3
const SAWMILL_WING: float = 1.2

var place: Vector2
var outward: Vector2
## Vrai si le modèle montre une porte ici. Sinon la route s'arrête au pied d'un mur, faute
## de mieux.
var is_drawn: bool = false


static func create(center: Vector2, direction: Vector2, radius: float) -> Doorway:
	var door := Doorway.new()
	door.outward = direction.normalized()
	door.place = center + door.outward * radius
	return door


## Portes de ce bâtiment : celle de sa façade, puis les côtés et l'arrière, au cas où rien
## ne mène à la première.
static func of_building(map: SeaMap, port: Port, index: int, balance: Balance) -> Array[Doorway]:
	return of_site(
		map, port.buildings[index], port.building_places[index], port.building_turns[index], balance
	)


## De même pour un bâtiment qui n'est pas encore debout.
static func of_site(
	map: SeaMap, building: int, place: Vector2, turn: int, balance: Balance
) -> Array[Doorway]:
	var wing: PortWing = PortExtension.wing_at(map, building, place)
	if wing != null:
		return wing.doors()
	var front: float = heading_of(map, building, place, turn)
	# Un Fort et une cabane de pêcheur s'ouvrent vers les terres.
	var doors: Array[Doorway] = _around(
		place, front + PI if building in [Building.FORT, Building.FISHING_HUT] else front, wall_of(building, balance)
	)
	if building == Building.SAWMILL:
		# Sa scie à eau et sa pépinière tiennent ses côtés.
		return [doors[0], doors[3]]
	return doors


## Portes du port : celle de son rempart, dos à la mer, puis les autres côtés.
static func of_port(map: SeaMap, port: Vector2, balance: Balance) -> Array[Doorway]:
	var sea: Vector2 = map.seaward(port)
	var doors: Array[Doorway] = _around(
		port, 0.0 if sea == Vector2.ZERO else sea.angle() + PI, balance.port_radius * QUAY
	)
	doors[0].place += doors[0].outward.rotated(-PI / 2.0) * PORT_GATE
	return doors


## Entrées de l'exploitation bâtie par ce port : dos à la roche, ou l'ouverture de sa clôture.
static func of_deposit(map: SeaMap, deposit: Deposit, port: Vector2) -> Array[Doorway]:
	if deposit.rock == Vector2.ZERO:
		return FarmGate.doors(
			deposit, map.gate_turn(deposit, port), map.farm_yard(deposit).outward
		)
	return _around(deposit.position, (-deposit.rock).angle(), FARM_WALL)


## Ce que les routes contournent autour de ce bâtiment : x et y, puis le rayon.
static func walls_of(
	map: SeaMap, building: int, place: Vector2, balance: Balance, turn: int = 0
) -> PackedVector3Array:
	var wing: PortWing = PortExtension.wing_at(map, building, place)
	if wing != null:
		return wing.walls()
	if building == Building.FORT:
		return walls_of_fort(place, heading_of(map, building, place))
	var walls: PackedVector3Array = [Vector3(place.x, place.y, wall_of(building, balance))]
	if building == Building.SAWMILL:
		for side: float in [-PI / 2.0, PI / 2.0]:
			var annex: Vector2 = (
				place + Vector2.from_angle(heading_of(map, building, place, turn) + side) * SAWMILL_ASIDE
			)
			walls.append(Vector3(annex.x, annex.y, SAWMILL_WING))
	return walls


## `front` : direction du large.
static func walls_of_fort(place: Vector2, front: float) -> PackedVector3Array:
	var walls: PackedVector3Array = [Vector3(place.x, place.y, Balance.FORT_RADIUS)]
	for corner: int in 4:
		var bastion: Vector2 = (
			place + Vector2.from_angle(front + PI / 4.0 + corner * PI / 2.0) * BASTION
		)
		walls.append(Vector3(bastion.x, bastion.y, BASTION_RADIUS))
	return walls


## Du milieu d'un bâtiment à son mur. Le Fort remplit sa place.
static func wall_of(building: int, balance: Balance) -> float:
	return balance.radius_of(building) * (1.0 if building == Building.FORT else WALL)


## Direction de la façade d'un bâtiment : le joueur, puis les crans choisis. Une aile du
## port, le Fort et une cabane de pêcheur regardent la mer.
static func heading_of(map: SeaMap, building: int, place: Vector2, turn: int = 0) -> float:
	var wing: PortWing = PortExtension.wing_at(map, building, place)
	if wing != null:
		return wing.heading().angle()
	if building == Building.FORT:
		return map.port_plan_near(place).shore.sea().angle()
	if building == Building.FISHING_HUT:
		var sea: Vector2 = map.seaward(place)
		return FRONT if sea.is_zero_approx() else sea.angle()
	return FRONT - turn * Building.TURN_ANGLE


## Un pas dehors, face à la porte.
func step_out(distance: float) -> Vector2:
	return place + outward * distance


static func _around(center: Vector2, front: float, radius: float) -> Array[Doorway]:
	var doors: Array[Doorway] = []
	for turn: float in [0.0, PI / 2.0, -PI / 2.0, PI]:
		doors.append(create(center, Vector2.from_angle(front + turn), radius))
	doors[0].is_drawn = true
	return doors
