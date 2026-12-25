class_name BuildingRepairSystem
extends GameSystem
## Un bâtiment abîmé par des soldats perd de la solidité, puis disparaît avec son
## effet : sa place redevient libre. Une unité de colons du port le répare contre des
## ressources, payées au départ.

## La cible est l'unité de colons, le point est la place du bâtiment.
const REPAIR: StringName = &"repair_building"
## Un bâtiment vient de s'écrouler.
const DESTROYED: StringName = &"building_destroyed"

## Absorbe les arrondis des comptes.
const MARGIN: float = 0.001


static func repair_order(settlers_id: int, place: Vector2) -> Order:
	return Order.create(REPAIR, [], place, settlers_id)


## Abîme le bâtiment posé à cette place, s'il est encore debout.
static func damage(state: Match, port: Port, place: Vector2, amount: float) -> void:
	var index: int = port.building_at(place)
	if index < 0:
		return
	port.building_damage[index] += amount
	if port.building_damage[index] < state.balance.building_solidity(port.building_levels[index]) - MARGIN:
		return
	state.emit_event(MatchEvent.create(DESTROYED, {
		"building": port.buildings[index], "owner_id": port.owner_id, "position": place,
	}), FogOfWar.witnesses(state, [place], [port.owner_id]))
	port.remove_building(index)
	for unit: Settlers in state.settlers_of(port):
		if unit.is_working_on(place):
			unit.stop_working()
	_evict(state, port)


func order_types() -> Array[StringName]:
	return [REPAIR]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	var settlers: Settlers = state.settlers.get(order.target_id)
	if settlers == null or settlers.owner_id != player_id:
		return "Ces colons ne sont pas à vous"
	if settlers.is_building():
		return "Ces colons travaillent déjà"
	var port: Port = state.ports[settlers.port_id]
	var index: int = port.building_at(order.target)
	if index < 0:
		return "Il n'y a pas de bâtiment de ce port ici"
	if port.building_damage[index] <= MARGIN:
		return "Bâtiment intact"
	if UpgradeSystem.is_under_way(state.settlers_of(port), order.target):
		return "Des colons y travaillent déjà"
	var lacking: Dictionary[int, int] = Cost.missing(
		state.ports_of(player_id), state.balance.building_repair_price(port.building_damage[index])
	)
	return "" if lacking.is_empty() else "Il manque %s" % Cost.text(lacking)


func apply_order(state: Match, player_id: int, order: Order) -> void:
	var settlers: Settlers = state.settlers[order.target_id]
	var port: Port = state.ports[settlers.port_id]
	var lost: float = port.building_damage[port.building_at(order.target)]
	Cost.take(state.ports_of(player_id, port.id), state.balance.building_repair_price(lost))
	settlers.is_repairing = true
	settlers.building_place = order.target
	settlers.building_time_left = lost / state.balance.building_repair_per_second
	settlers.turn_back()


func tick(state: Match, delta: float) -> void:
	for settlers: Settlers in state.settlers.values():
		if not settlers.is_repairing or settlers.is_away():
			continue
		var before: float = settlers.building_time_left
		var is_done: bool = BuildingSystem.work(state, settlers, delta)
		var port: Port = state.ports[settlers.port_id]
		var index: int = port.building_at(settlers.building_place)
		var left: float = port.building_damage[index] - (
			(before - settlers.building_time_left) * state.balance.building_repair_per_second
		)
		port.building_damage[index] = left if left > MARGIN else 0.0
		if is_done or left <= MARGIN:
			settlers.stop_working()


## Une maison détruite ne loge plus personne : une unité attendue, sinon une unité
## sans chantier, quitte le port.
static func _evict(state: Match, port: Port) -> void:
	while state.settlers_of(port).size() + port.settlers_due.size() > port.max_settlers():
		if not port.settlers_due.is_empty():
			port.settlers_due.remove_at(port.settlers_due.size() - 1)
			continue
		var units: Array[Settlers] = state.settlers_of(port)
		var leaving: Settlers = units[-1]
		for unit: Settlers in units:
			if not unit.is_building():
				leaving = unit
		state.settlers.erase(leaving.id)
