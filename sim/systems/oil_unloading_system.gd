class_name OilUnloadingSystem
extends GameSystem
## Un navire envoyé décharger son huile de baleine rejoint un port de son joueur. Chez
## un marchand, elle entre dans le stock, d'où un autre navire l'emmène en Europe. Un
## port pirate la revend aussitôt en contrebande.

const UNLOAD: StringName = &"unload_oil"

## Envoyé au pirate qui vend, avec les points gagnés.
const SOLD: StringName = &"oil_sold"


static func unload_order(ship_ids: Array[int], port_id: int) -> Order:
	return Order.create(UNLOAD, ship_ids, Vector2.ZERO, port_id)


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
	if not order.ship_ids.any(func(id: int) -> bool:
		return Goods.WHALE_OIL in state.ships[id].hold
	):
		return "Aucune huile de baleine à bord"
	if _is_merchant(state, port) and not _has_space(state, port):
		return "Les réserves d'huile de ce port sont pleines"
	return ""


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	var port: Port = state.ports[order.target_id]
	for ship_id: int in order.ship_ids:
		var ship: Ship = state.ships[ship_id]
		if Goods.WHALE_OIL in ship.hold:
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
		if _is_merchant(state, port):
			while Goods.WHALE_OIL in ship.hold and _has_space(state, port):
				ship.hold.erase(Goods.WHALE_OIL)
				port.add_goods(Goods.WHALE_OIL)
		else:
			_sell(state, ship)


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


func _is_merchant(state: Match, port: Port) -> bool:
	return Faction.is_merchant(state.players[port.owner_id].faction)


func _has_space(state: Match, port: Port) -> bool:
	return port.stock_of(Goods.WHALE_OIL) < port.stockpile_limit(state.balance)
