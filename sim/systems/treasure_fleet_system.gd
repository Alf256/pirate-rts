class_name TreasureFleetSystem
extends GameSystem
## Flotte des Indes : quand le stock d'or d'un port est plein, un galion part l'exporter en
## Europe, sous escorte. Personne ne les commande. Les points tombent quand le galion quitte la
## carte : d'ici là, on peut le couler ou le prendre.

## Envoyés au propriétaire du port.
const SENT: StringName = &"treasure_fleet_sent"
const SOLD: StringName = &"treasure_fleet_sold"
const LOST: StringName = &"treasure_fleet_lost"

## Place de l'escorte : d'un côté du galion, puis de l'autre.
const ESCORT_GAP: float = 24.0
## Absorbe les arrondis du compte à rebours.
const TIME_MARGIN: float = 0.001


func tick(state: Match, delta: float) -> void:
	for player: Player in state.players.values():
		if state.balance.skill_bonus(player.id, &"treasure_fleet") > 0:
			_load_fleet(state, player, delta)
	for ship: Ship in state.ships.values():
		if ship.is_trader and ship.is_treasure:
			_sail(state, ship)


## L'attente ne court qu'une fois la flotte précédente arrivée ou perdue.
func _load_fleet(state: Match, player: Player, delta: float) -> void:
	for ship: Ship in state.ships.values():
		if ship.is_treasure and ship.owner_id == player.id:
			return
	player.fleet_wait = maxf(player.fleet_wait - delta, 0.0)
	if player.fleet_wait > TIME_MARGIN:
		return
	for port: Port in state.ports_of(player.id):
		if port.stock_of(Goods.GOLD) >= port.stockpile_limit(state.balance):
			_send(state, port)
			player.fleet_wait = state.balance.treasure_fleet_delay
			return


func _send(state: Match, port: Port) -> void:
	var galleon: Ship = _launch(state, port, ShipClass.GALLEON, 0)
	for _load: int in mini(state.balance.treasure_fleet_load, port.stock_of(Goods.GOLD)):
		port.take_goods(Goods.GOLD)
		galleon.hold.append(Goods.GOLD)
	var escorts: int = state.balance.treasure_fleet_escorts + state.balance.skill_bonus(
		port.owner_id, &"treasure_escorts"
	)
	for rank: int in escorts:
		_launch(state, port, ShipClass.FRIGATE, rank + 1).escorted_id = galleon.id
	state.emit_event(
		MatchEvent.create(SENT, {"position": galleon.position}), [port.owner_id]
	)


## Au large du port, côte à côte.
func _launch(state: Match, port: Port, ship_class: int, rank: int) -> Ship:
	var quay: Vector2 = state.navigation.nearest_navigable(port.position)
	var out: Vector2 = port.position.direction_to(quay)
	var ship: Ship = state.add_ship(
		port.owner_id,
		state.navigation.nearest_navigable(quay + (out * ESCORT_GAP + _beside(out, rank))),
		out.angle(), ship_class
	)
	ship.is_trader = true
	ship.is_treasure = true
	ship.escort_rank = rank
	return ship


## Place de ce rang, à droite puis à gauche du galion, de plus en plus loin.
static func _beside(heading: Vector2, rank: int) -> Vector2:
	if rank == 0:
		return Vector2.ZERO
	var side: float = 1.0 if rank % 2 == 1 else -1.0
	return heading.orthogonal() * side * ESCORT_GAP * ceilf(rank / 2.0)


## L'escorte d'un galion perdu ou arrivé finit seule la route.
func _sail(state: Match, ship: Ship) -> void:
	var galleon: Ship = state.ships.get(ship.escorted_id)
	if galleon != null and galleon.is_treasure:
		ship.has_destination = true
		ship.destination = state.navigation.nearest_navigable(
			galleon.position + _beside(galleon.forward(), ship.escort_rank)
		)
		return
	if ship.escorted_id != 0:
		ship.escorted_id = 0
		ship.has_destination = false
	if VoyageSystem.is_at_europe_edge(state, ship):
		if ship.escort_rank == 0:
			_sell(state, ship)
		state.ships.erase(ship.id)
	elif not ship.has_destination:
		ship.has_destination = true
		ship.destination = VoyageSystem.europe_edge_point(state, ship.position.y)


func _sell(state: Match, ship: Ship) -> void:
	var points: int = 0
	for goods: int in ship.hold:
		points += UniqueBuilding.export_points(state, ship.owner_id, goods)
		QuestSystem.advance(state, ship.owner_id, QuestKind.Goal.EXPORT, goods)
	state.add_score(ship.owner_id, points)
	state.emit_event(MatchEvent.create(
		SOLD, {"position": ship.position, "points": points}
	), [ship.owner_id])


## Coulé ou pris : son propriétaire l'apprend.
static func lose(state: Match, ship: Ship) -> void:
	if ship.is_trader and ship.is_treasure and ship.escort_rank == 0:
		state.emit_event(MatchEvent.create(LOST, {"position": ship.position}), [ship.owner_id])
