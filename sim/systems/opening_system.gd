class_name OpeningSystem
extends GameSystem
## Un gisement est d'abord sauvage. Le joueur fait bâtir son exploitation depuis le menu du
## port, contre des ressources ; elle travaille ensuite seule. Le bois n'en a pas besoin : il
## vient des arbres.

const OPEN: StringName = &"open_deposit"


static func open_order(settlers_id: int, goods: int) -> Order:
	var order: Order = Order.create(OPEN, [], Vector2.ZERO, settlers_id)
	order.goods = goods
	return order


## Gisement où ce port peut bâtir cette exploitation, ou rien.
static func site_of(map: SeaMap, port: Port, reach: float, goods: int) -> Deposit:
	return map.deposit_for(port.position, reach, goods) if is_wild(port, goods) else null


## Vrai si récolter cette ressource demande d'abord de bâtir. `settlers` : ceux du port.
static func is_needed(port: Port, settlers: Array[Settlers], goods: int) -> bool:
	return is_wild(port, goods) and not settlers.any(
		func(unit: Settlers) -> bool: return unit.is_opening and unit.opening_goods == goods
	)


static func is_wild(port: Port, goods: int) -> bool:
	return goods != Goods.WOOD and goods in port.harvestable and goods not in port.opened


## Pourquoi on ne peut pas encore récolter cette ressource, et comment faire.
static func explain(goods: int) -> String:
	return "À bâtir d'abord : %s, dans le menu du port" % Deposit.EXPLOITATIONS[goods].to_lower()


## Pourquoi ce port ne donne jamais cette ressource, ou "".
static func absence_of(port: Port, faction: int, goods: int) -> String:
	if goods in port.harvestable:
		return ""
	if not Goods.is_natural(goods):
		return "Cette ressource se fabrique, elle ne se récolte pas"
	if not Goods.can_harvest(faction, goods):
		return "Les pirates ne récoltent pas ce qui s'exporte : ils le volent"
	return "Ce port n'a pas de gisement de cette ressource à portée"


func order_types() -> Array[StringName]:
	return [OPEN]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	var settlers: Settlers = state.settlers.get(order.target_id)
	if settlers == null or settlers.owner_id != player_id:
		return "Ces colons ne sont pas à vous"
	var port: Port = state.ports[settlers.port_id]
	var absence: String = absence_of(port, state.players[player_id].faction, order.goods)
	if not absence.is_empty():
		return absence
	if order.goods == Goods.WOOD:
		return "Le bois vient des arbres : il n'y a rien à bâtir"
	if not is_wild(port, order.goods):
		return "Ce port l'a déjà"
	if not is_needed(port, state.settlers_of(port), order.goods):
		return "Cette exploitation est déjà en chantier"
	if settlers.is_building():
		return "Ces colons travaillent déjà"
	return Cost.refusal(state.balance, state.ports_of(player_id), state.balance.opening_cost)


func apply_order(state: Match, player_id: int, order: Order) -> void:
	var settlers: Settlers = state.settlers[order.target_id]
	var port: Port = state.ports[settlers.port_id]
	Cost.pay(state.balance, state.ports_of(player_id, port.id), state.balance.opening_cost)
	settlers.turn_back()
	settlers.is_opening = true
	settlers.opening_goods = order.goods
	settlers.building_place = site_of(
		state.map, port, state.balance.harvest_range, order.goods
	).position
	settlers.building_time_left = state.balance.work_time_of(player_id, state.balance.opening_time)


func tick(state: Match, delta: float) -> void:
	for settlers: Settlers in state.settlers.values():
		if not settlers.is_opening or settlers.is_away():
			continue
		if BuildingSystem.work(state, settlers, delta):
			state.ports[settlers.port_id].opened.append(settlers.opening_goods)
			settlers.is_opening = false
