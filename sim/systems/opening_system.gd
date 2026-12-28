class_name OpeningSystem
extends GameSystem
## Un gisement est d'abord sauvage. Le joueur fait bâtir son exploitation depuis le menu du
## port, contre des ressources ; elle travaille ensuite seule. Le bois n'en a pas besoin : il
## vient des arbres.

const OPEN: StringName = &"open_deposit"
## Une maison reste d'équerre avec sa clôture.
const QUARTERS: int = 4


## `turn` : quarts de tour que le joueur donne à la maison.
static func open_order(port_id: int, goods: int, turn: int = 0) -> Order:
	var order: Order = Order.create(OPEN, [], Vector2.ZERO, port_id)
	order.goods = goods
	order.text = str(turn)
	return order


## Gisement où ce port peut bâtir cette exploitation, ou rien.
static func site_of(map: SeaMap, port: Port, reach: float, goods: int) -> Deposit:
	return map.deposit_for(port.position, reach, goods) if is_wild(port, goods) else null


## Vrai si récolter cette ressource demande d'abord de bâtir. `sites` : travaux du port.
static func is_needed(port: Port, sites: Array[Worksite], goods: int) -> bool:
	return is_wild(port, goods) and not sites.any(func(site: Worksite) -> bool:
		return site.kind == Worksite.Kind.EXPLOITATION and site.goods == goods
	)


static func is_wild(port: Port, goods: int) -> bool:
	return goods != Goods.WOOD and goods in port.harvestable and goods not in port.opened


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
	var port: Port = state.ports.get(order.target_id)
	if port == null or port.owner_id != player_id:
		return "Ce port n'est pas à vous"
	if not order.text.is_empty() and not (order.text.is_valid_int() and int(order.text) in range(QUARTERS)):
		return "Cet angle n'existe pas"
	var absence: String = absence_of(port, state.players[player_id].faction, order.goods)
	if not absence.is_empty():
		return absence
	if order.goods == Goods.WOOD:
		return "Le bois vient des arbres : il n'y a rien à bâtir"
	if not is_wild(port, order.goods):
		return "Ce port l'a déjà"
	if not is_needed(port, state.worksites_of(port), order.goods):
		return "Cette exploitation est déjà en chantier"
	return Credit.refusal(state.balance, port, state.balance.opening_cost)


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	var port: Port = state.ports[order.target_id]
	var deposit: Deposit = site_of(state.map, port, state.balance.harvest_range, order.goods)
	var site: Worksite = Worksite.create(
		Worksite.Kind.EXPLOITATION, deposit.position,
		state.balance.work_time_of(port, state.balance.opening_time)
	)
	site.goods = order.goods
	site.turn = int(order.text)
	WorksiteSystem.start(state, port, site, state.balance.opening_cost)


func tick(state: Match, _delta: float) -> void:
	for site: Worksite in WorksiteSystem.finish(state, Worksite.Kind.EXPLOITATION):
		var port: Port = state.ports[site.port_id]
		port.opened.append(site.goods)
		port.opened_turns[site.goods] = site.turn
