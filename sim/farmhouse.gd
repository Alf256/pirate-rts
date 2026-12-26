class_name Farmhouse
extends RefCounted
## La maison d'une exploitation, bâtie avec elle : son niveau est celui de l'exploitation.
## Sa place, à côté du gisement, reste libre dès le début de la partie. La maison d'une
## scierie tient sur la place de la scierie.

const NAMES: Array[String] = ["Cabane", "Chaumière", "Ferme", "Grande ferme", "Manoir agricole"]
## Du milieu du gisement à celui de la maison.
const DISTANCE: float = 10.6
const TURNS: int = 16
## La maison se tient sur le côté : ni contre la roche, ni devant l'entrée.
const ROOM_FROM_ROCK: float = PI * 0.36
const ROOM_FROM_ENTRANCE: float = PI * 0.24
## Devant l'exploitation, elle la cacherait au joueur.
const VIEW_COST: float = 0.5
const FAULT: float = 100.0


static func title(level: int) -> String:
	return NAMES[level - 1]


## La meilleure place autour de ce gisement. `SeaMap.farmhouse_place` la retient.
static func find_place(map: SeaMap, deposit: Deposit) -> Vector2:
	var balance := Balance.new()
	var best: Vector2 = deposit.position
	var least: float = INF
	for turn: int in TURNS:
		var direction := Vector2.from_angle(TAU * turn / TURNS)
		var place: Vector2 = deposit.position + direction * DISTANCE
		var cost: float = (
			FAULT * _faults(map, balance, deposit, place)
			+ _unevenness(map, balance, place)
			+ VIEW_COST * direction.dot(Vector2.from_angle(Doorway.FRONT))
		)
		if cost < least:
			least = cost
			best = place
	return best


## Ce qui empêche cette place : le sol, la roche, l'entrée, le port ou un autre gisement.
static func _faults(map: SeaMap, balance: Balance, deposit: Deposit, place: Vector2) -> int:
	var direction: float = deposit.position.angle_to_point(place)
	var faults: int = int(
		not BuildingGround.refusal_of_ground(balance, map, Building.HOUSE, place).is_empty()
	)
	if deposit.rock != Vector2.ZERO:
		faults += int(absf(angle_difference(direction, deposit.rock.angle())) < ROOM_FROM_ROCK)
		faults += int(
			absf(angle_difference(direction, (-deposit.rock).angle())) < ROOM_FROM_ENTRANCE
		)
	for port: Vector2 in map.all_ports():
		if port.distance_to(deposit.position) > balance.harvest_range:
			continue
		if deposit.rock == Vector2.ZERO:
			faults += int(absf(angle_difference(
				direction, deposit.position.angle_to_point(port)
			)) < ROOM_FROM_ENTRANCE)
		faults += int(port.distance_to(place) < balance.port_radius + balance.building_radius)
		for reserved: Vector2 in map.extension_places(port):
			faults += int(reserved.distance_to(place) < balance.building_radius * 2.0)
	for other: Deposit in map.deposits:
		faults += int(
			other != deposit
			and other.position.distance_to(place) < Forest.DEPOSIT_CLEARING + balance.building_radius
		)
	return faults


static func _unevenness(map: SeaMap, balance: Balance, place: Vector2) -> float:
	if map.islands.is_empty():
		return 0.0
	var lowest: float = map.height_at(place)
	var highest: float = lowest
	for index: int in BuildingGround.EDGES:
		var height: float = map.height_at(
			place + Vector2.from_angle(TAU * index / BuildingGround.EDGES) * balance.building_radius
		)
		lowest = minf(lowest, height)
		highest = maxf(highest, height)
	return highest - lowest
