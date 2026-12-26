class_name SmugglerSystem
extends GameSystem
## Comptoir pirate : un contrebandier d'Europe vient de temps en temps y échanger des
## cargaisons volées contre de l'or et des points. Personne ne le commande. Coulé ou pris, il
## ne perd que ce qu'il porte.

## Envoyés au propriétaire du port.
const CALLED: StringName = &"smuggler_called"
const SOLD: StringName = &"smuggler_sold"

## Ce qu'il achète : ce que l'Europe veut et que les pirates volent ou distillent. L'huile se
## vend déjà au port, et l'or est sa monnaie.
const BOUGHT: Array[int] = [Goods.SPICES, Goods.FURS, Goods.RUM]
## Absorbe les arrondis du compte à rebours.
const TIME_MARGIN: float = 0.001


## Faux pour un comptoir pris par un joueur qui n'a pas la compétence.
static func is_open(balance: Balance, port: Port) -> bool:
	return port.has_building(Building.SMUGGLERS_POST) and (
		Building.is_unlocked(balance, port.owner_id, Building.SMUGGLERS_POST)
	)


## Cargaisons prises à l'abordage : le comptoir les garde, s'il lui reste de la place.
static func stash(state: Match, player_id: int, stolen: Array[int]) -> void:
	for goods: int in stolen:
		if goods not in BOUGHT:
			continue
		for port: Port in state.ports_of(player_id):
			if is_open(state.balance, port) and (
				port.stock_of(goods) < port.stockpile_limit(state.balance)
			):
				port.add_goods(goods)
				break


func tick(state: Match, delta: float) -> void:
	for player: Player in state.players.values():
		player.smuggler_wait = maxf(player.smuggler_wait - delta, 0.0)
		if player.smuggler_wait <= TIME_MARGIN:
			_call_ship(state, player)
	for ship: Ship in state.ships.values():
		if ship.is_trader and ship.is_smuggler:
			_sail(state, ship, delta)


## Un seul à la fois, et seulement s'il a de quoi acheter.
func _call_ship(state: Match, player: Player) -> void:
	for port: Port in state.ports_of(player.id):
		if not is_open(state.balance, port) or not _has_stolen_goods(port):
			continue
		for ship: Ship in state.ships.values():
			if ship.is_smuggler and ship.owner_id == player.id:
				return
		var smuggler: Ship = TradingPostSystem.send_trader(state, port)
		smuggler.is_smuggler = true
		TradingPostSystem.fill(
			smuggler, Goods.GOLD,
			state.balance.smuggler_load_of(player.id) * _price_in(state.balance, port)
		)
		player.smuggler_wait = state.balance.smuggler_delay_of(player.id)
		state.emit_event(MatchEvent.create(CALLED), [player.id])
		return


func _has_stolen_goods(port: Port) -> bool:
	return BOUGHT.any(func(goods: int) -> bool: return port.stock_of(goods) > 0)


## Or pour chaque cargaison.
func _price_in(balance: Balance, port: Port) -> int:
	return balance.smugglers_gold[port.building_level(Building.SMUGGLERS_POST) - 1]


func _sail(state: Match, ship: Ship, delta: float) -> void:
	var port: Port = state.ports.get(ship.trade_port_id)
	if port == null:
		if TradingPostSystem.sails_home(state, ship, delta):
			_reward(state, ship)
	elif port.owner_id != ship.owner_id or not is_open(state.balance, port):
		_turn_back(ship)
	elif TradingPostSystem.reaches_port(state, ship, port):
		_turn_back(ship)
		_trade(state, port, ship)


func _turn_back(ship: Ship) -> void:
	ship.trade_port_id = 0
	ship.has_destination = false


## Il paie ce qu'il trouve, et garde l'or de ce qui manque. L'or va au stock, même au-delà
## de sa limite.
func _trade(state: Match, port: Port, ship: Ship) -> void:
	var bought: Array[int] = []
	for goods: int in BOUGHT:
		while bought.size() < state.balance.smuggler_load_of(port.owner_id) and (
			port.stock_of(goods) > 0
		):
			port.take_goods(goods)
			bought.append(goods)
	if bought.is_empty():
		return
	for _load: int in mini(bought.size() * _price_in(state.balance, port), ship.hold.size()):
		port.add_goods(Goods.GOLD)
	ship.hold.assign(bought)
	ship.quay_time_left = state.balance.trader_quay_time


func _reward(state: Match, ship: Ship) -> void:
	var points: int = ship.hold.size() * state.balance.smuggled_points
	state.add_score(ship.owner_id, points)
	state.emit_event(MatchEvent.create(
		SOLD, {"position": ship.position, "points": points}
	), [ship.owner_id])
