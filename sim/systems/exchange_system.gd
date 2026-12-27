class_name ExchangeSystem
extends GameSystem
## Un navire envoyé échanger rejoint un port de son joueur et y reste à quai jusqu'à son
## prochain ordre. À quai, le joueur emporte et dépose ce qu'il veut, sans attendre. Un port
## pirate revend aussitôt en contrebande l'huile qu'on y dépose, sauf ce que garde son phare.

const DOCK: StringName = &"dock"
const TAKE: StringName = &"take_goods"
const DROP: StringName = &"drop_goods"
## Texte de l'ordre qui emporte ou dépose tout ce qui tient, pas une seule cargaison.
const ALL: String = "all"

## Envoyé au pirate qui vend de l'huile, avec les points gagnés.
const SOLD: StringName = &"oil_sold"


static func dock_order(ship_ids: Array[int], port_id: int) -> Order:
	return Order.create(DOCK, ship_ids, Vector2.ZERO, port_id)


static func take_order(ship_id: int, port_id: int, goods: int, is_all: bool = false) -> Order:
	return _exchange_order(TAKE, ship_id, port_id, goods, is_all)


## `Goods.NONE` : tout ce qui est à bord.
static func drop_order(ship_id: int, port_id: int, goods: int, is_all: bool = false) -> Order:
	return _exchange_order(DROP, ship_id, port_id, goods, is_all)


static func is_docked(balance: Balance, ship: Ship, port: Port) -> bool:
	return (
		ship.exchange_port_id == port.id and ship.owner_id == port.owner_id
		and ship.position.distance_to(port.position) <= balance.port_loading_range
	)


## Raison pour laquelle ce navire ne peut pas emporter cette ressource, ou vide.
## `ports` : ceux de son joueur.
static func take_refusal(
	balance: Balance, ship: Ship, port: Port, ports: Array[Port], goods: int
) -> String:
	if port.stock_of(goods) == 0:
		return "Ce port n'en a pas en stock"
	if Sawmill.is_breaking_reserve(balance, ports, {goods: 1}):
		return Sawmill.kept_text(balance)
	if ship.room_for(balance, goods) == 0:
		return "La cale est pleine"
	return ""


## Raison pour laquelle ce port ne prend pas cette ressource, ou vide.
static func drop_refusal(balance: Balance, ship: Ship, port: Port, goods: int) -> String:
	if goods not in ship.hold:
		return "Ce navire n'en a pas à bord"
	if not is_smuggled(balance, port, goods) and (
		port.stock_of(goods) >= port.stockpile_limit(balance)
	):
		return "Les réserves de ce port sont pleines"
	return ""


static func is_smuggled(balance: Balance, port: Port, goods: int) -> bool:
	return (
		goods == Goods.WHALE_OIL and balance.factions.get(port.owner_id) == Faction.PIRATE
		and port.stock_of(goods) >= LightSystem.oil_kept(balance, port)
	)


static func _exchange_order(
	type: StringName, ship_id: int, port_id: int, goods: int, is_all: bool
) -> Order:
	var order: Order = Order.create(type, [ship_id], Vector2.ZERO, port_id)
	order.goods = goods
	order.text = ALL if is_all else ""
	return order


func order_types() -> Array[StringName]:
	return [DOCK, TAKE, DROP]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	if order.ship_ids.is_empty():
		return "Aucun navire sélectionné"
	if not state.ports.has(order.target_id):
		return "Port introuvable"
	var port: Port = state.ports[order.target_id]
	if port.owner_id != player_id:
		return "Ce port n'est pas à vous"
	if order.type == DOCK:
		if _with_a_hold(state, order.ship_ids).is_empty():
			return "Un radeau ne transporte pas de cargaison"
		return ""
	var ship: Ship = state.ships[order.ship_ids[0]]
	if order.ship_ids.size() > 1 or not is_docked(state.balance, ship, port):
		return "Ce navire n'est pas à quai"
	if order.type == TAKE:
		if order.goods not in Goods.ALL:
			return "Ressource inconnue"
		return take_refusal(state.balance, ship, port, state.ports_of(player_id), order.goods)
	return _drop_rejection(state, ship, port, order.goods)


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	var port: Port = state.ports[order.target_id]
	if order.type == DOCK:
		_dock(state, port, order.ship_ids)
		return
	var ship: Ship = state.ships[order.ship_ids[0]]
	var is_all: bool = order.text == ALL
	if order.type == TAKE:
		_take(state, ship, port, order.goods, is_all)
	elif order.goods == Goods.NONE:
		for goods: int in Goods.ALL:
			_drop(state, ship, port, goods, true)
	else:
		_drop(state, ship, port, order.goods, is_all)


func tick(state: Match, _delta: float) -> void:
	for ship: Ship in state.ships.values():
		if ship.exchange_port_id == 0:
			continue
		var port: Port = state.ports.get(ship.exchange_port_id)
		if port == null or port.owner_id != ship.owner_id:
			ship.exchange_port_id = 0
		elif is_docked(state.balance, ship, port):
			ship.has_destination = false


func _dock(state: Match, port: Port, ship_ids: Array[int]) -> void:
	for ship: Ship in _with_a_hold(state, ship_ids):
		ship.cancel_orders()
		ship.exchange_port_id = port.id
		ship.has_destination = true
		ship.destination = state.navigation.nearest_navigable(port.position)


func _with_a_hold(state: Match, ship_ids: Array[int]) -> Array[Ship]:
	var ships: Array[Ship] = []
	for ship_id: int in ship_ids:
		if state.balance.holds_of(state.ships[ship_id]) > 0:
			ships.append(state.ships[ship_id])
	return ships


## Pour tout déposer, il suffit que le port prenne une des ressources à bord.
func _drop_rejection(state: Match, ship: Ship, port: Port, goods: int) -> String:
	if goods != Goods.NONE:
		return drop_refusal(state.balance, ship, port, goods)
	var refusal: String = "La cale est vide"
	for aboard: int in ship.hold:
		refusal = drop_refusal(state.balance, ship, port, aboard)
		if refusal.is_empty():
			break
	return refusal


func _take(state: Match, ship: Ship, port: Port, goods: int, is_all: bool) -> void:
	var ports: Array[Port] = state.ports_of(port.owner_id)
	while take_refusal(state.balance, ship, port, ports, goods).is_empty():
		port.take_goods(goods)
		ship.hold.append(goods)
		if not is_all:
			return


func _drop(state: Match, ship: Ship, port: Port, goods: int, is_all: bool) -> void:
	var points: int = 0
	while drop_refusal(state.balance, ship, port, goods).is_empty():
		ship.hold.erase(goods)
		if is_smuggled(state.balance, port, goods):
			ship.gain_experience(state.balance)
			points += state.balance.smuggled_oil_points
		else:
			port.add_goods(goods)
		if not is_all:
			break
	if points > 0:
		state.add_score(ship.owner_id, points)
		state.emit_event(MatchEvent.create(
			SOLD, {"position": ship.position, "points": points}
		), [ship.owner_id])
