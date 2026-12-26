class_name Farmhouse
extends RefCounted
## La maison d'une exploitation, bâtie avec elle : son niveau est celui de l'exploitation.
## Sa place, à côté du gisement, reste libre dès le début de la partie. La maison d'une
## scierie tient sur la place de la scierie.

const NAMES: Array[String] = ["Cabane", "Chaumière", "Ferme", "Grande ferme", "Manoir agricole"]
## Du milieu d'une carrière ou d'une mine au bord de sa cour.
const ROCK_SIDE: float = 6.4
const TURNS: int = 16
## La cour se tient sur le côté : ni contre la roche, ni devant l'entrée.
const ROOM_FROM_ROCK: float = PI * 0.36
const ROOM_FROM_ENTRANCE: float = PI * 0.24
## Devant l'exploitation, la maison la cacherait au joueur.
const VIEW_COST: float = 0.5
const FAULT: float = 100.0
## Une cour ne descend pas dans l'eau.
const LOWEST: float = 0.3


static func title(level: int) -> String:
	return NAMES[level - 1]


## La meilleure cour contre ce gisement. `SeaMap.farm_yard` la retient.
static func find_yard(map: SeaMap, deposit: Deposit) -> FarmYard:
	var balance := Balance.new()
	var best: FarmYard = null
	var least: float = INF
	for yard: FarmYard in _yards_around(map, deposit):
		var cost: float = (
			FAULT * _faults(map, balance, deposit, yard)
			+ _unevenness(map, yard)
			+ VIEW_COST * yard.outward.dot(Vector2.from_angle(Doorway.FRONT))
		)
		if cost < least:
			least = cost
			best = yard
	return best


## Contre l'un des trois côtés fermés d'une clôture, ou à côté d'une roche.
static func _yards_around(map: SeaMap, deposit: Deposit) -> Array[FarmYard]:
	var yards: Array[FarmYard] = []
	if deposit.rock != Vector2.ZERO:
		for turn: int in TURNS:
			yards.append(FarmYard.create(
				deposit.position, Vector2.from_angle(TAU * turn / TURNS), ROCK_SIDE, FarmYard.WIDTH
			))
		return yards
	var gate: float = FarmGate.find_turn(map, deposit, map.nearest_port(deposit.position))
	for side: float in [PI, PI / 2.0, -PI / 2.0]:
		var outward: Vector2 = Vector2.DOWN.rotated(side)
		yards.append(FarmYard.create(
			deposit.position, outward.rotated(gate), absf(outward.dot(FarmGate.FENCE)),
			absf(outward.orthogonal().dot(FarmGate.FENCE)) * 2.0
		))
	return yards


## Ce qui empêche cette cour : le sol, la roche, l'entrée, le port ou un autre gisement.
static func _faults(map: SeaMap, balance: Balance, deposit: Deposit, yard: FarmYard) -> int:
	var faults: int = int(not BuildingGround.refusal_of_ground(
		balance, map, Building.HOUSE, yard.place
	).is_empty())
	if not map.islands.is_empty():
		for edge: Vector2 in yard.edges():
			faults += int(map.height_at(edge) < LOWEST)
	if deposit.rock != Vector2.ZERO:
		var direction: float = yard.outward.angle()
		faults += int(absf(angle_difference(direction, deposit.rock.angle())) < ROOM_FROM_ROCK)
		faults += int(
			absf(angle_difference(direction, (-deposit.rock).angle())) < ROOM_FROM_ENTRANCE
		)
	for port: Vector2 in map.all_ports():
		if port.distance_to(deposit.position) > balance.harvest_range:
			continue
		faults += int(yard.distance_to(port) < balance.port_radius)
		for reserved: Vector2 in map.extension_places(port):
			faults += int(yard.distance_to(reserved) < balance.building_radius)
	for other: Deposit in map.deposits:
		faults += int(
			other != deposit and yard.distance_to(other.position) < Forest.DEPOSIT_CLEARING
		)
	return faults


static func _unevenness(map: SeaMap, yard: FarmYard) -> float:
	if map.islands.is_empty():
		return 0.0
	var lowest: float = map.height_at(yard.place)
	var highest: float = lowest
	for edge: Vector2 in yard.edges():
		var height: float = map.height_at(edge)
		lowest = minf(lowest, height)
		highest = maxf(highest, height)
	return highest - lowest
