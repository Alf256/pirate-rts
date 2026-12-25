class_name LoadingSystem
extends GameSystem
## Un navire envoyé charger rejoint son port, puis prend une cargaison de la
## ressource demandée, ou deux s'il a deux cales. Il attend sur place celles qui
## manquent ; un autre ordre le fait partir avec ce qu'il a.

const LOAD: StringName = &"load"


static func load_order(ship_ids: Array[int], port_id: int, goods: int) -> Order:
	var order: Order = Order.create(LOAD, ship_ids, Vector2.ZERO, port_id)
	order.goods = goods
	return order


func order_types() -> Array[StringName]:
	return [LOAD]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	if order.ship_ids.is_empty():
		return "Aucun navire sélectionné"
	if not state.ports.has(order.target_id):
		return "Port introuvable"
	if state.ports[order.target_id].owner_id != player_id:
		return "Ce port n'est pas à vous"
	if not Faction.is_merchant(state.players[player_id].faction):
		return "Les pirates n'exportent rien vers l'Europe"
	if not Goods.is_exportable(order.goods):
		return "Cette ressource ne s'exporte pas : elle sert dans tes ports"
	if order.goods not in state.ports[order.target_id].offered_goods():
		return "Ce port n'a pas cette ressource"
	for ship_id: int in order.ship_ids:
		if state.ships[ship_id].has_room(state.balance):
			return ""
	if state.ships[order.ship_ids[0]].is_raft:
		return "Un radeau ne transporte pas de cargaison"
	return "La cale est pleine"


## Les navires déjà chargés du groupe gardent leur ordre en cours.
func apply_order(state: Match, _player_id: int, order: Order) -> void:
	var port: Port = state.ports[order.target_id]
	for ship_id: int in order.ship_ids:
		var ship: Ship = state.ships[ship_id]
		if not ship.has_room(state.balance):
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
		while port.stock_of(ship.loading_goods) > 0 and ship.has_room(state.balance):
			port.take_goods(ship.loading_goods)
			ship.hold.append(ship.loading_goods)
		if not ship.has_room(state.balance):
			ship.loading_port_id = 0
			ship.loading_goods = Goods.NONE
