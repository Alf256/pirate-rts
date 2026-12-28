class_name UpgradeSystem
extends GameSystem
## Un port améliore un de ses bâtiments, la maison d'une de ses exploitations ou lui-même,
## contre des ressources que ses charrettes y portent. L'ouvrage garde l'effet de son niveau
## pendant les travaux.

## La cible est le port, le point est la place du bâtiment. Une scierie s'améliore comme un
## bâtiment.
const UPGRADE_BUILDING: StringName = &"upgrade_building"
## De même, et la ressource est celle de l'exploitation.
const UPGRADE_EXPLOITATION: StringName = &"upgrade_exploitation"
const UPGRADE_PORT: StringName = &"upgrade_port"

const PLAIN: String = "Les Indigènes n'améliorent que leur camp de dressage"


static func building_order(port_id: int, place: Vector2) -> Order:
	return Order.create(UPGRADE_BUILDING, [], place, port_id)


static func exploitation_order(port_id: int, goods: int) -> Order:
	var order: Order = Order.create(UPGRADE_EXPLOITATION, [], Vector2.ZERO, port_id)
	order.goods = goods
	return order


static func port_order(port_id: int) -> Order:
	return Order.create(UPGRADE_PORT, [], Vector2.ZERO, port_id)


func order_types() -> Array[StringName]:
	return [UPGRADE_BUILDING, UPGRADE_EXPLOITATION, UPGRADE_PORT]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	var port: Port = state.ports.get(order.target_id)
	if port == null or port.owner_id != player_id:
		return "Ce port n'est pas à vous"
	if order.type == UPGRADE_BUILDING and port.building_at(order.target) < 0:
		return "Il n'y a pas de bâtiment de ce port ici"
	if order.type == UPGRADE_EXPLOITATION and not (
		order.goods in port.opened and order.goods in port.harvestable
	):
		return "Ce port n'a pas cette exploitation"
	if state.players[player_id].faction == Faction.ISLANDER and _is_plain(port, order):
		return PLAIN
	if _level(port, order) >= Balance.MAX_LEVEL:
		return "Niveau maximum atteint"
	var sites: Array[Worksite] = state.worksites_of(port)
	if order.type == UPGRADE_EXPLOITATION and WorksiteSystem.is_farm_under_way(sites, order.goods):
		return "Des travaux y sont déjà en cours"
	if WorksiteSystem.is_under_way(sites, _place(state, port, order)):
		return "Des travaux y sont déjà en cours"
	return Credit.refusal(state.balance, port, _cost(state, port, order))


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	var port: Port = state.ports[order.target_id]
	var site: Worksite = Worksite.create(
		Worksite.Kind.UPGRADE, _place(state, port, order),
		state.balance.work_time_of(port, state.balance.upgrade_time[_level(port, order) - 1])
	)
	if order.type == UPGRADE_EXPLOITATION:
		site.goods = order.goods
		site.road_end = _deposit(state, port, order.goods).position
	WorksiteSystem.start(state, port, site, _cost(state, port, order))


func tick(state: Match, _delta: float) -> void:
	for site: Worksite in WorksiteSystem.finish(state, Worksite.Kind.UPGRADE):
		var port: Port = state.ports[site.port_id]
		if site.goods != Goods.NONE:
			port.opened_levels[site.goods] = port.opened_level(site.goods) + 1
		elif site.place == port.position:
			port.level += 1
		else:
			port.building_levels[port.building_at(site.place)] += 1


## Aucun bâtiment ne peut se trouver à la place du port.
func _place(state: Match, port: Port, order: Order) -> Vector2:
	match order.type:
		UPGRADE_PORT:
			return port.position
		UPGRADE_EXPLOITATION:
			return state.map.farmhouse_place(_deposit(state, port, order.goods))
	return order.target


## Une exploitation d'Indigènes, sauf leur camp de dressage.
func _is_plain(port: Port, order: Order) -> bool:
	return (order.type == UPGRADE_EXPLOITATION and order.goods != Goods.FURS) or (
		order.type == UPGRADE_BUILDING
		and Building.is_exploitation(port.buildings[port.building_at(order.target)])
	)


func _deposit(state: Match, port: Port, goods: int) -> Deposit:
	return state.map.deposit_for(port.position, state.balance.harvest_range, goods)


func _level(port: Port, order: Order) -> int:
	match order.type:
		UPGRADE_PORT:
			return port.level
		UPGRADE_EXPLOITATION:
			return port.opened_level(order.goods)
	return port.building_levels[port.building_at(order.target)]


func _cost(state: Match, port: Port, order: Order) -> Dictionary[int, int]:
	var building: int = Building.NONE
	match order.type:
		UPGRADE_BUILDING:
			building = port.buildings[port.building_at(order.target)]
		UPGRADE_EXPLOITATION:
			building = Building.HOUSE
	return state.balance.upgrade_price(
		building, _level(port, order), state.players[port.owner_id].faction
	)
