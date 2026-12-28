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
const ROOM_FROM_PORT: float = PI * 0.22
## Devant l'exploitation, la maison la cacherait au joueur.
const VIEW_COST: float = 0.5
const FAULT: float = 100.0
## Une cour ne descend pas dans l'eau.
const LOWEST: float = 0.3
## Une hauteur du côté du joueur cacherait la maison, le moulin ou la boulangerie : pente de
## son regard, et jusqu'où la chercher.
const VIEWER: float = PI / 4.0
const SIGHT_SLOPE: float = 0.7
const SIGHT: float = 120.0
const SIGHT_STEP: float = 2.0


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
			for mill_side: int in _mill_sides(deposit.goods):
				var yard: FarmYard = FarmYard.create(
					deposit.position, Vector2.from_angle(TAU * turn / TURNS), ROCK_SIDE, FarmYard.WIDTH
				)
				yard.mill_side = mill_side
				yards.append(yard)
		return yards
	var gate: float = FarmGate.find_turn(map, deposit, map.nearest_port(deposit.position))
	for side: float in [PI, PI / 2.0, -PI / 2.0]:
		var outward: Vector2 = Vector2.DOWN.rotated(side)
		for mill_side: int in _mill_sides(deposit.goods):
			var yard: FarmYard = FarmYard.create(
				deposit.position, outward.rotated(gate), absf(outward.dot(FarmGate.FENCE)),
				absf(outward.orthogonal().dot(FarmGate.FENCE)) * 2.0
			)
			yard.mill_side = mill_side
			yard.has_wheat = deposit.goods == Goods.FOOD
			# Le blé ne ferme pas l'entrée du premier champ.
			var towards_wheat: Vector2 = (yard.wheat_place() - deposit.position).rotated(-gate)
			if towards_wheat.normalized().dot(Vector2.DOWN) < 0.7:
				yards.append(yard)
	return yards


## Les côtés à essayer pour ce que la cour gagnera : le moulin d'un champ, l'indigoterie d'une
## carrière. Les autres n'ont rien à ajouter.
static func _mill_sides(goods: int) -> Array[int]:
	return [0] if FarmExtension.in_yard(goods) == FarmExtension.NONE else [-1, 1]


## Ce qui empêche cette cour : le sol, la roche, l'entrée, le port ou un autre gisement.
static func _faults(map: SeaMap, balance: Balance, deposit: Deposit, yard: FarmYard) -> int:
	var faults: int = int(not BuildingGround.refusal_of_ground(
		balance, map, Building.HOUSE, yard.place
	).is_empty())
	if not map.islands.is_empty():
		for edge: Vector2 in yard.edges():
			faults += int(map.height_at(edge) < LOWEST)
	if yard.mill_side != 0:
		faults += int(not BuildingGround.refusal_of_ground(
			balance, map, Building.HOUSE, yard.mill_place()
		).is_empty())
		for spot: Vector2 in [yard.place, yard.mill_place()]:
			# Pire qu'une pente, que les travaux aplanissent.
			faults += 2 * int(_is_hidden(map, spot))
	if yard.has_wheat:
		faults += int(not BuildingGround.refusal_of_ground(
			balance, map, Building.HOUSE, yard.bakery_place()
		).is_empty())
		faults += int(_is_hidden(map, yard.bakery_place()))
		faults += int(map.height_at(yard.wheat_place()) < LOWEST)
	if deposit.rock != Vector2.ZERO:
		var direction: float = yard.outward.angle()
		faults += int(absf(angle_difference(direction, deposit.rock.angle())) < ROOM_FROM_ROCK)
		faults += int(
			absf(angle_difference(direction, (-deposit.rock).angle())) < ROOM_FROM_ENTRANCE
		)
		if yard.mill_side != 0:
			var aside: float = (yard.mill_place() - deposit.position).angle()
			faults += int(
				absf(angle_difference(aside, (-deposit.rock).angle())) < ROOM_FROM_ENTRANCE
			)
			# Agrandie, la cour barrerait la route du port.
			var port: Vector2 = map.nearest_port(deposit.position) - deposit.position
			var middle: Vector2 = yard.middle() - deposit.position
			faults += int(absf(middle.angle_to(port)) < ROOM_FROM_PORT)
	for port: Vector2 in map.all_ports():
		if port.distance_to(deposit.position) > balance.harvest_range:
			continue
		faults += int(yard.distance_to(port) < balance.port_radius)
		faults += int(map.port_plan(port).is_reserved(yard.place, yard.reach()))
		if yard.mill_side != 0:
			faults += int(map.port_plan(port).is_reserved(yard.mill_place(), FarmYard.MILL_ROOM))
		if yard.has_wheat:
			faults += int(
				map.port_plan(port).is_reserved(yard.bakery_place(), FarmYard.BAKERY_ROOM)
			)
			faults += int(
				map.port_plan(port).is_reserved(yard.wheat_place(), yard.wheat_size().length() / 2.0)
			)
	for other: Deposit in map.deposits:
		faults += int(
			other != deposit and yard.distance_to(other.position) < Forest.DEPOSIT_CLEARING
		)
	return faults


static func _is_hidden(map: SeaMap, place: Vector2) -> bool:
	if map.islands.is_empty():
		return false
	var foot: float = map.height_at(place)
	var towards: Vector2 = Vector2.from_angle(VIEWER)
	for aside: float in [-FarmYard.MILL_ROOM, 0.0, FarmYard.MILL_ROOM]:
		var from: Vector2 = place + towards.orthogonal() * aside
		var walked: float = SIGHT_STEP
		while walked <= SIGHT:
			if map.height_at(from + towards * walked) > foot + walked * SIGHT_SLOPE:
				return true
			walked += SIGHT_STEP
	return false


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
