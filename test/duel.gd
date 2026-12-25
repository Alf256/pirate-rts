class_name Duel
extends RefCounted
## Combat à un contre un entre deux navires joués par des scripts. Les deux jouent
## pareil : ils tirent de loin en s'approchant, déclenchent leur capacité au contact,
## puis attaquent ; un pirate va à l'abordage. Comme des joueurs, ils visent un peu à
## côté et réagissent avec du retard, d'après un tirage fixé d'avance.

const DISTANCES: Array[float] = [25.0, 50.0, 80.0, 120.0]
## Cap de l'adversaire : de face, de travers, en fuite.
const HEADINGS: Array[float] = [PI, PI / 2.0, 0.0]
const LONGEST: float = 400.0
const CONTACT: float = 35.0
## Temps entre deux décisions.
const TURN: float = 0.25
## Écart de visée, en radians, et chance de réagir à chaque décision.
const AIM_ERROR: float = 0.15
const ALERTNESS: float = 0.25
## Nettement plus rapide et portant plus loin, un navire reste hors de portée.
const KITING_SPEED: float = 1.4
const KITING_MARGIN: float = 8.0


## Victoires de chaque navire, le premier puis le second. Chaque situation se joue dans les deux sens : chacun
## attaque à son tour.
static func fight_all(
	one: int, other: int, balance: Balance, classes: Array[int] = [ShipClass.NONE, ShipClass.NONE]
) -> Array[int]:
	var factions: Array[int] = [one, other]
	var wins: Array[int] = [0, 0]
	var dice := RandomNumberGenerator.new()
	for distance: float in DISTANCES:
		for heading: float in HEADINGS:
			for first: int in 2:
				var second: int = 1 - first
				dice.seed = hash([distance, heading, [factions[first], factions[second]]])
				var winner: int = fight(
					factions[first], factions[second], distance, heading, balance, dice,
					[classes[first], classes[second]]
				)
				if winner != 0:
					wins[first if winner == 1 else second] += 1
	return wins


## Renvoie le vainqueur, 1 ou 2, ou 0 s'il n'y en a pas. Le premier attaque ; le second
## réagit au premier tir ou dès qu'il est proche.
static func fight(
	one: int, other: int, distance: float, heading: float, balance: Balance,
	dice: RandomNumberGenerator, classes: Array[int] = [ShipClass.NONE, ShipClass.NONE]
) -> int:
	var simulation := TestFleet.without_flagships(Simulation.new(MatchConfig.create(
		[one, other], [Vector2.ZERO, Vector2(distance, 0)], 100000, SeaMap.open_sea(),
		[Vector2(-3000, 3000), Vector2(3000, 3000)]
	), balance))
	var state: Match = simulation._state
	var ships: Array[Ship] = [state.ships[1], state.ships[2]]
	ships[1].heading = heading
	for index: int in 2:
		ships[index].ship_class = classes[index]
		ships[index].hull = balance.max_hull_of(ships[index])
	var velocities: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
	var is_alert: bool = false
	while state.time < LONGEST:
		is_alert = (
			is_alert or ships[1].hull < balance.max_hull_of(ships[1])
			or ships[0].position.distance_to(ships[1].position) < CONTACT
		)
		if dice.randf() < ALERTNESS:
			_play(simulation, ships[0], ships[1], velocities[1], dice.randfn(0.0, AIM_ERROR))
		if is_alert and dice.randf() < ALERTNESS:
			_play(simulation, ships[1], ships[0], velocities[0], dice.randfn(0.0, AIM_ERROR))
		var before: Array[Vector2] = [ships[0].position, ships[1].position]
		simulation.advance(TURN)
		for index: int in 2:
			velocities[index] = (ships[index].position - before[index]) / TURN
		for index: int in 2:
			var foe: Ship = ships[1 - index]
			if foe.hull <= 0.0 or foe.owner_id != 2 - index:
				return index + 1 if ships[index].hull > 0.0 else 0
	return 0


static func _keeps_away(balance: Balance, ship: Ship, foe: Ship) -> bool:
	return (
		balance.long_shot_max_range_of(ship) > balance.long_shot_max_range_of(foe) + KITING_MARGIN * 2.0
		and balance.factor_of(ship, &"speed") > balance.factor_of(foe, &"speed") * KITING_SPEED
	)


## `velocity` : celle de l'ennemi, pour viser devant lui.
static func _play(
	simulation: Simulation, ship: Ship, foe: Ship, velocity: Vector2, aim_error: float
) -> void:
	var balance: Balance = simulation._state.balance
	var distance: float = ship.position.distance_to(foe.position)
	if distance < CONTACT and AbilitySystem.is_ready(ship):
		simulation.submit(ship.owner_id, AbilitySystem.use_order([ship.id]))
	if ship.is_charging():
		if LongShotSystem.range_for(balance, ship, ship.long_charge) > distance + 10.0:
			var flight: float = distance / (
				balance.long_shot_speed * balance.factor_of(ship, &"long_shot_speed")
			)
			var aim: Vector2 = foe.position + velocity * flight - ship.position
			simulation.submit(ship.owner_id, LongShotSystem.fire_order(
				[ship.id], ship.position + aim.rotated(aim_error)
			))
	elif LongShotSystem.can_charge(ship):
		simulation.submit(ship.owner_id, LongShotSystem.charge_order([ship.id]))
	if _keeps_away(balance, ship, foe):
		var reach: float = balance.long_shot_max_range_of(ship) - KITING_MARGIN
		var closest: float = balance.long_shot_max_range_of(foe) + KITING_MARGIN
		if distance < closest or distance > reach:
			var away: Vector2 = foe.position.direction_to(ship.position)
			simulation.submit(ship.owner_id, MovementSystem.move_order(
				[ship.id], ship.position + away * (40.0 if distance < closest else -40.0)
			))
		return
	if ship.attack_target_id == foe.id or ship.boarding_target_id == foe.id:
		return
	if simulation._state.players[ship.owner_id].faction == Faction.PIRATE:
		simulation.submit(ship.owner_id, BoardingSystem.board_order([ship.id], foe.id))
	else:
		simulation.submit(ship.owner_id, AttackSystem.attack_order([ship.id], foe.id))
