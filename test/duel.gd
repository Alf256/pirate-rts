class_name Duel
extends RefCounted
## Combat à un contre un entre deux navires joués par des scripts. Les deux jouent pareil :
## ils attaquent, et déclenchent leur capacité au contact ; un pirate va à l'abordage. Les
## canons tirent seuls. Le hasard des tirs est fixé d'avance.

const DISTANCES: Array[float] = [25.0, 50.0, 80.0, 120.0]
## Cap de l'adversaire : de face, de travers, en fuite.
const HEADINGS: Array[float] = [PI, PI / 2.0, 0.0]
const LONGEST: float = 600.0
const CONTACT: float = 35.0
## Temps entre deux décisions, et chance de réagir à chacune.
const TURN: float = 0.25
const ALERTNESS: float = 0.25


## Victoires de chaque navire, le premier puis le second. Chaque situation se joue dans les
## deux sens : chacun attaque à son tour.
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
	state.dice.seed = dice.randi()
	var ships: Array[Ship] = [state.ships[1], state.ships[2]]
	ships[1].heading = heading
	for index: int in 2:
		ships[index].ship_class = classes[index]
		ships[index].hull = balance.max_hull_of(ships[index])
		ships[index].guns = balance.standard_guns(ships[index], [one, other][index] as int)
	var is_alert: bool = false
	while state.time < LONGEST:
		is_alert = (
			is_alert or ships[1].hull < balance.max_hull_of(ships[1])
			or ships[0].position.distance_to(ships[1].position) < CONTACT
		)
		if dice.randf() < ALERTNESS:
			_play(simulation, ships[0], ships[1])
		if is_alert and dice.randf() < ALERTNESS:
			_play(simulation, ships[1], ships[0])
		simulation.advance(TURN)
		for index: int in 2:
			var foe: Ship = ships[1 - index]
			if foe.hull <= 0.0 or foe.owner_id != 2 - index:
				return index + 1 if ships[index].hull > 0.0 else 0
	return 0


static func _play(simulation: Simulation, ship: Ship, foe: Ship) -> void:
	if ship.position.distance_to(foe.position) < CONTACT and AbilitySystem.is_ready(ship):
		simulation.submit(ship.owner_id, AbilitySystem.use_order([ship.id]))
	if ship.attack_target_id == foe.id or ship.boarding_target_id == foe.id:
		return
	if simulation._state.players[ship.owner_id].faction == Faction.PIRATE:
		simulation.submit(ship.owner_id, BoardingSystem.board_order([ship.id], foe.id))
	else:
		simulation.submit(ship.owner_id, AttackSystem.attack_order([ship.id], foe.id))
