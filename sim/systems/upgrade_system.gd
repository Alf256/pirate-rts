class_name UpgradeSystem
extends GameSystem
## Une unité de colons améliore un bâtiment de son port, ou le port lui-même,
## contre des ressources. Il garde l'effet de son niveau pendant le travail.

## La cible est l'unité de colons, le point est la place du bâtiment.
const UPGRADE_BUILDING: StringName = &"upgrade_building"
const UPGRADE_PORT: StringName = &"upgrade_port"


static func building_order(settlers_id: int, place: Vector2) -> Order:
	return Order.create(UPGRADE_BUILDING, [], place, settlers_id)


static func port_order(settlers_id: int) -> Order:
	return Order.create(UPGRADE_PORT, [], Vector2.ZERO, settlers_id)


## Vrai si une de ces unités améliore ou répare déjà ce qui se trouve à cette place.
static func is_under_way(settlers: Array[Settlers], place: Vector2) -> bool:
	return settlers.any(func(unit: Settlers) -> bool:
		return unit.is_working_on(place)
	)


func order_types() -> Array[StringName]:
	return [UPGRADE_BUILDING, UPGRADE_PORT]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	var settlers: Settlers = state.settlers.get(order.target_id)
	if settlers == null or settlers.owner_id != player_id:
		return "Ces colons ne sont pas à vous"
	if settlers.is_building():
		return "Ces colons travaillent déjà"
	var port: Port = state.ports[settlers.port_id]
	var place: Vector2 = _place(port, order)
	if order.type == UPGRADE_BUILDING and port.building_at(place) < 0:
		return "Il n'y a pas de bâtiment de ce port ici"
	if order.type == UPGRADE_BUILDING and Building.is_exploitation(
		port.buildings[port.building_at(place)]
	):
		return "Une scierie ne s'améliore pas"
	if _level(port, place) >= Balance.MAX_LEVEL:
		return "Niveau maximum atteint"
	if is_under_way(state.settlers_of(port), place):
		return "Des colons y travaillent déjà"
	return Cost.refusal(state.balance, state.ports_of(player_id), _cost(state, port, place))


func apply_order(state: Match, player_id: int, order: Order) -> void:
	var settlers: Settlers = state.settlers[order.target_id]
	var port: Port = state.ports[settlers.port_id]
	var place: Vector2 = _place(port, order)
	Cost.pay(state.balance, state.ports_of(player_id, port.id), _cost(state, port, place))
	settlers.is_upgrading = true
	settlers.building_place = place
	settlers.building_time_left = state.balance.work_time_of(
		player_id, state.balance.upgrade_time[_level(port, place) - 1]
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
		if index < 0:
			port.level += 1
		else:
			port.building_levels[index] += 1
		settlers.is_upgrading = false


## Aucun bâtiment ne peut se trouver à la place du port.
func _place(port: Port, order: Order) -> Vector2:
	return port.position if order.type == UPGRADE_PORT else order.target


func _level(port: Port, place: Vector2) -> int:
	var index: int = port.building_at(place)
	return port.level if index < 0 else port.building_levels[index]


func _cost(state: Match, port: Port, place: Vector2) -> Dictionary[int, int]:
	var index: int = port.building_at(place)
	var building: int = Building.NONE if index < 0 else port.buildings[index]
	return Cost.for_faction(
		state.balance.upgrade_cost(building, _level(port, place)),
		state.players[port.owner_id].faction
	)
