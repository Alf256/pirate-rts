class_name UpgradeSystem
extends GameSystem
## Une unité de colons améliore un bâtiment de son port, la maison d'une de ses
## exploitations ou le port lui-même, contre des ressources. Il garde l'effet de son niveau
## pendant le travail.

## La cible est l'unité de colons, le point est la place du bâtiment. Une scierie
## s'améliore comme un bâtiment.
const UPGRADE_BUILDING: StringName = &"upgrade_building"
## De même, et la ressource est celle de l'exploitation.
const UPGRADE_EXPLOITATION: StringName = &"upgrade_exploitation"
const UPGRADE_PORT: StringName = &"upgrade_port"


static func building_order(settlers_id: int, place: Vector2) -> Order:
	return Order.create(UPGRADE_BUILDING, [], place, settlers_id)


static func exploitation_order(settlers_id: int, goods: int) -> Order:
	var order: Order = Order.create(UPGRADE_EXPLOITATION, [], Vector2.ZERO, settlers_id)
	order.goods = goods
	return order


static func port_order(settlers_id: int) -> Order:
	return Order.create(UPGRADE_PORT, [], Vector2.ZERO, settlers_id)


## Vrai si une de ces unités améliore ou répare déjà ce qui se trouve à cette place.
static func is_under_way(settlers: Array[Settlers], place: Vector2) -> bool:
	return settlers.any(func(unit: Settlers) -> bool:
		return unit.is_working_on(place)
	)


## De même pour l'exploitation de cette ressource.
static func is_exploitation_under_way(settlers: Array[Settlers], goods: int) -> bool:
	return settlers.any(func(unit: Settlers) -> bool:
		return unit.is_upgrading and unit.opening_goods == goods
	)


func order_types() -> Array[StringName]:
	return [UPGRADE_BUILDING, UPGRADE_EXPLOITATION, UPGRADE_PORT]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	var settlers: Settlers = state.settlers.get(order.target_id)
	if settlers == null or settlers.owner_id != player_id:
		return "Ces colons ne sont pas à vous"
	if settlers.is_building():
		return "Ces colons travaillent déjà"
	var port: Port = state.ports[settlers.port_id]
	if order.type == UPGRADE_BUILDING and port.building_at(order.target) < 0:
		return "Il n'y a pas de bâtiment de ce port ici"
	if order.type == UPGRADE_EXPLOITATION and not (
		order.goods in port.opened and order.goods in port.harvestable
	):
		return "Ce port n'a pas cette exploitation"
	if _level(port, order) >= Balance.MAX_LEVEL:
		return "Niveau maximum atteint"
	var units: Array[Settlers] = state.settlers_of(port)
	if (
		is_exploitation_under_way(units, order.goods) if order.type == UPGRADE_EXPLOITATION
		else is_under_way(units, _place(state, port, order))
	):
		return "Des colons y travaillent déjà"
	return Cost.refusal(state.balance, state.ports_of(player_id), _cost(state, port, order))


func apply_order(state: Match, player_id: int, order: Order) -> void:
	var settlers: Settlers = state.settlers[order.target_id]
	var port: Port = state.ports[settlers.port_id]
	Cost.pay(state.balance, state.ports_of(player_id, port.id), _cost(state, port, order))
	settlers.is_upgrading = true
	settlers.building_place = _place(state, port, order)
	settlers.opening_goods = order.goods if order.type == UPGRADE_EXPLOITATION else Goods.NONE
	settlers.building_time_left = state.balance.work_time_of(
		player_id, state.balance.upgrade_time[_level(port, order) - 1]
	)
	settlers.turn_back()


func tick(state: Match, delta: float) -> void:
	for settlers: Settlers in state.settlers.values():
		if not settlers.is_upgrading or settlers.is_away():
			continue
		if not BuildingSystem.work(state, settlers, delta):
			continue
		var port: Port = state.ports[settlers.port_id]
		var index: int = port.building_at(settlers.building_place)
		if settlers.opening_goods != Goods.NONE:
			port.opened_levels[settlers.opening_goods] = port.opened_level(settlers.opening_goods) + 1
			settlers.opening_goods = Goods.NONE
		elif index < 0:
			port.level += 1
		else:
			port.building_levels[index] += 1
		settlers.is_upgrading = false


## Aucun bâtiment ne peut se trouver à la place du port.
func _place(state: Match, port: Port, order: Order) -> Vector2:
	match order.type:
		UPGRADE_PORT:
			return port.position
		UPGRADE_EXPLOITATION:
			return state.map.farmhouse_place(state.map.deposit_for(
				port.position, state.balance.harvest_range, order.goods
			))
	return order.target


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
	return Cost.for_faction(
		state.balance.upgrade_cost(building, _level(port, order)),
		state.players[port.owner_id].faction
	)
