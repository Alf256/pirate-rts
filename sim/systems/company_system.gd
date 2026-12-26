class_name CompanySystem
extends GameSystem
## Traité avec la Compagnie des Indes : quand un port du joueur déborde d'une ressource que
## l'Europe achète, un navire marchand vient en chercher et la vend, sans que le joueur
## fasse le voyage. Un seul à la fois. Coulé ou pris, il ne perd que ce qu'il porte.

## Envoyés au propriétaire du port.
const CALLED: StringName = &"company_called"
const SOLD: StringName = &"company_sold"

## Absorbe les arrondis du compte à rebours.
const TIME_MARGIN: float = 0.001


## Ressources à vendre dont le stock de ce port est plein. Le joueur garde ainsi de quoi
## bâtir : la Compagnie ne prend que ce qui bloque sa production.
static func surplus(balance: Balance, port: Port) -> Array[int]:
	return Goods.EXPORTED.filter(func(goods: int) -> bool:
		return port.stock_of(goods) >= port.stockpile_limit(balance)
	)


func tick(state: Match, delta: float) -> void:
	for player: Player in state.players.values():
		if state.balance.skill_bonus(player.id, &"company_ship") > 0:
			_call_ship(state, player, delta)
	for ship: Ship in state.ships.values():
		if ship.is_trader and ship.is_company:
			_sail(state, ship, delta)


## L'attente ne court qu'une fois le navire précédent parti ou perdu.
func _call_ship(state: Match, player: Player, delta: float) -> void:
	for ship: Ship in state.ships.values():
		if ship.is_company and ship.owner_id == player.id:
			return
	player.company_wait = maxf(player.company_wait - delta, 0.0)
	if player.company_wait > TIME_MARGIN:
		return
	for port: Port in state.ports_of(player.id):
		if surplus(state.balance, port).is_empty():
			continue
		TradingPostSystem.send_trader(state, port).is_company = true
		player.company_wait = state.balance.company_delay
		state.emit_event(MatchEvent.create(CALLED), [player.id])
		return


func _sail(state: Match, ship: Ship, delta: float) -> void:
	var port: Port = state.ports.get(ship.trade_port_id)
	if port == null:
		if TradingPostSystem.sails_home(state, ship, delta):
			_sell(state, ship)
	elif port.owner_id != ship.owner_id:
		_turn_back(ship)
	elif TradingPostSystem.reaches_port(state, ship, port):
		_turn_back(ship)
		_load(state, port, ship)


func _turn_back(ship: Ship) -> void:
	ship.trade_port_id = 0
	ship.has_destination = false


## Si le stock a baissé entre-temps, il repart à vide.
func _load(state: Match, port: Port, ship: Ship) -> void:
	for goods: int in surplus(state.balance, port):
		while ship.hold.size() < state.balance.company_load and port.stock_of(goods) > 0:
			port.take_goods(goods)
			ship.hold.append(goods)
	if not ship.hold.is_empty():
		ship.quay_time_left = state.balance.trader_quay_time


func _sell(state: Match, ship: Ship) -> void:
	var points: int = 0
	for goods: int in ship.hold:
		points += UniqueBuilding.export_points(state, ship.owner_id, goods)
		points += state.balance.company_extra_points
		QuestSystem.advance(state, ship.owner_id, QuestKind.Goal.EXPORT, goods)
	state.add_score(ship.owner_id, points)
	state.emit_event(MatchEvent.create(
		SOLD, {"position": ship.position, "points": points}
	), [ship.owner_id])
