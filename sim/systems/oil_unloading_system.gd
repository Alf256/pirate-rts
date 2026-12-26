class_name OilUnloadingSystem
extends GameSystem
## Un navire envoyé décharger sa pêche rejoint un port de son joueur. Chez un marchand,
## l'huile entre dans le stock, d'où un autre navire l'emmène en Europe. Un port pirate la
## revend aussitôt en contrebande, sauf ce que gardent son phare et son feu. La nourriture d'un baleinier entre dans le stock.

const UNLOAD: StringName = &"unload_oil"

## Envoyé au pirate qui vend, avec les points gagnés.
const SOLD: StringName = &"oil_sold"


static func unload_order(ship_ids: Array[int], port_id: int) -> Order:
	return Order.create(UNLOAD, ship_ids, Vector2.ZERO, port_id)


## Ce que ce navire peut laisser dans un port, l'huile d'abord.
static func catch_aboard(ship: Ship) -> Array[int]:
	var found: Array[int] = []
	if Goods.WHALE_OIL in ship.hold:
		found.append(Goods.WHALE_OIL)
	if ship.ship_class == ShipClass.WHALER and Goods.FOOD in ship.hold:
		found.append(Goods.FOOD)
	return found


func order_types() -> Array[StringName]:
	return [UNLOAD]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	if order.ship_ids.is_empty():
		return "Aucun navire sélectionné"
	if not state.ports.has(order.target_id):
		return "Port introuvable"
	var port: Port = state.ports[order.target_id]
	if port.owner_id != player_id:
		return "Ce port n'est pas à vous"
	var aboard: Array[int] = []
	for ship_id: int in order.ship_ids:
		aboard.append_array(catch_aboard(state.ships[ship_id]))
	if aboard.is_empty():
		return "Aucune huile de baleine ni nourriture à bord"
	if not aboard.any(func(goods: int) -> bool: return _is_wanted(state, port, goods)):
		return "Les réserves de ce port sont pleines"
	return ""


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	var port: Port = state.ports[order.target_id]
	for ship_id: int in order.ship_ids:
		var ship: Ship = state.ships[ship_id]
		if not catch_aboard(ship).is_empty():
			ship.cancel_orders()
			ship.unloading_port_id = port.id
			ship.has_destination = true
			ship.destination = state.navigation.nearest_navigable(port.position)


func tick(state: Match, _delta: float) -> void:
	for ship: Ship in state.ships.values():
		if ship.unloading_port_id == 0:
			continue
		var port: Port = state.ports.get(ship.unloading_port_id)
		if port == null or port.owner_id != ship.owner_id:
			ship.unloading_port_id = 0
			continue
		if ship.position.distance_to(port.position) > state.balance.port_loading_range:
			continue
		ship.unloading_port_id = 0
		ship.has_destination = false
		for goods: int in catch_aboard(ship):
			if _is_smuggled(state, port, goods):
				while goods in ship.hold and (
					port.stock_of(goods) < LightSystem.oil_kept(state.balance, port)
				):
					ship.hold.erase(goods)
					port.add_goods(goods)
				if goods in ship.hold:
					_sell(state, ship)
			while goods in ship.hold and _is_wanted(state, port, goods):
				ship.hold.erase(goods)
				port.add_goods(goods)


## Chaque cargaison vendue compte pour l'expérience, comme à l'export.
func _sell(state: Match, ship: Ship) -> void:
	var points: int = 0
	while Goods.WHALE_OIL in ship.hold:
		ship.hold.erase(Goods.WHALE_OIL)
		ship.gain_experience(state.balance)
		points += state.balance.smuggled_oil_points
	state.add_score(ship.owner_id, points)
	state.emit_event(MatchEvent.create(
		SOLD, {"position": ship.position, "points": points}
	), [ship.owner_id])


func _is_smuggled(state: Match, port: Port, goods: int) -> bool:
	return goods == Goods.WHALE_OIL and (
		not Faction.is_merchant(state.players[port.owner_id].faction)
	)


func _is_wanted(state: Match, port: Port, goods: int) -> bool:
	return (
		_is_smuggled(state, port, goods)
		or port.stock_of(goods) < port.stockpile_limit(state.balance)
	)
