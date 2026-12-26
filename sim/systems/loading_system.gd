class_name LoadingSystem
extends GameSystem
## Un navire envoyé charger rejoint son port, puis prend une cargaison de la
## ressource demandée, ou deux s'il a deux cales. Il attend sur place celles qui
## manquent ; un autre ordre le fait partir avec ce qu'il a. Un baleinier de tout camp prend
## aussi du bois, de quoi réparer ses baleinières.

const LOAD: StringName = &"load"


static func load_order(ship_ids: Array[int], port_id: int, goods: int) -> Order:
	var order: Order = Order.create(LOAD, ship_ids, Vector2.ZERO, port_id)
	order.goods = goods
	return order


## Cargaisons de cette ressource que ce navire peut encore prendre.
static func room_for(balance: Balance, ship: Ship, goods: int) -> int:
	var room: int = maxi(balance.holds_of(ship) - ship.hold.size(), 0)
	if goods != Goods.WOOD:
		return room
	if ship.ship_class != ShipClass.WHALER:
		return 0
	var needed: int = balance.whaleboats * balance.whaleboat_repair_wood
	return clampi(needed - ship.hold.count(Goods.WOOD), 0, room)


func order_types() -> Array[StringName]:
	return [LOAD]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	if order.ship_ids.is_empty():
		return "Aucun navire sélectionné"
	if not state.ports.has(order.target_id):
		return "Port introuvable"
	if state.ports[order.target_id].owner_id != player_id:
		return "Ce port n'est pas à vous"
	var is_repair_wood: bool = order.goods == Goods.WOOD and order.ship_ids.any(
		func(id: int) -> bool: return state.ships[id].ship_class == ShipClass.WHALER
	)
	if not is_repair_wood and not Faction.is_merchant(state.players[player_id].faction):
		return "Les pirates n'exportent rien vers l'Europe"
	if not is_repair_wood and not Goods.is_exportable(order.goods):
		return "Cette ressource ne s'exporte pas : elle sert dans vos ports"
	if order.goods not in state.ports[order.target_id].offered_goods():
		return "Ce port n'a pas cette ressource"
	for ship_id: int in order.ship_ids:
		if room_for(state.balance, state.ships[ship_id], order.goods) > 0:
			return ""
	if is_repair_wood and order.ship_ids.any(
		func(id: int) -> bool: return state.ships[id].has_room(state.balance)
	):
		return "Il y a déjà assez de bois à bord pour les baleinières"
	if state.ships[order.ship_ids[0]].is_raft:
		return "Un radeau ne transporte pas de cargaison"
	return "La cale est pleine"


## Les navires déjà chargés du groupe gardent leur ordre en cours.
func apply_order(state: Match, _player_id: int, order: Order) -> void:
	var port: Port = state.ports[order.target_id]
	for ship_id: int in order.ship_ids:
		var ship: Ship = state.ships[ship_id]
		if room_for(state.balance, ship, order.goods) == 0:
			continue
		ship.cancel_orders()
		ship.loading_port_id = port.id
		ship.loading_goods = order.goods
		ship.has_destination = true
		ship.destination = state.navigation.nearest_navigable(port.position)


func tick(state: Match, _delta: float) -> void:
	for ship: Ship in state.ships.values():
		var port: Port = state.ports.get(ship.loading_port_id)
		if port == null or port.owner_id != ship.owner_id:
			ship.loading_port_id = 0
			continue
		if ship.position.distance_to(port.position) > state.balance.port_loading_range:
			continue
		ship.has_destination = false
		while _can_give(state, port, ship.loading_goods) and (
			room_for(state.balance, ship, ship.loading_goods) > 0
		):
			port.take_goods(ship.loading_goods)
			ship.hold.append(ship.loading_goods)
		if room_for(state.balance, ship, ship.loading_goods) == 0:
			ship.loading_port_id = 0
			ship.loading_goods = Goods.NONE


## Le bois gardé pour la première scierie reste au port.
func _can_give(state: Match, port: Port, goods: int) -> bool:
	return port.stock_of(goods) > 0 and not Sawmill.is_breaking_reserve(
		state.balance, state.ports_of(port.owner_id), {goods: 1}
	)
