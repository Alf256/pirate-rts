class_name BuildingSystem
extends GameSystem
## Une unité de colons construit un bâtiment près de son port, à la place choisie
## par le joueur, au lieu de récolter. Une extension du port n'a qu'une place, que le
## joueur ne choisit pas. L'effet commence à la fin du chantier.

## Un type d'ordre par bâtiment. La cible est l'unité de colons.
const ORDERS: Dictionary[int, StringName] = {
	Building.WAREHOUSE: &"build_warehouse",
	Building.SHIPYARD: &"build_shipyard",
	Building.TOWER: &"build_tower",
	Building.HOUSE: &"build_house",
	Building.DISTILLERY: &"build_distillery",
	Building.CLOTH_WORKSHOP: &"build_cloth_workshop",
	Building.POWDER_MILL: &"build_powder_mill",
	Building.FUR_HOUSE: &"build_fur_house",
	Building.MISSION: &"build_mission",
	Building.TAVERN: &"build_tavern",
	Building.MUSKETEERS_HALL: &"build_musketeers_hall",
	Building.PRESIDIO: &"build_presidio",
	Building.TRADING_POST: &"build_trading_post",
	Building.ROYAL_ARSENAL: &"build_royal_arsenal",
	Building.MINT: &"build_mint",
	Building.WRECKERS_LIGHT: &"build_wreckers_light",
	Building.LIGHTHOUSE: &"build_lighthouse",
	Building.SAWMILL: &"build_sawmill",
}

## Absorbe les arrondis du compte à rebours.
const TIME_MARGIN: float = 0.001


## `turn` : crans dont le bâtiment est tourné.
static func build_order(
	settlers_id: int, building: int, place: Vector2, turn: int = 0
) -> Order:
	var order: Order = Order.create(ORDERS[building], [], place, settlers_id)
	order.goods = turn
	return order


func order_types() -> Array[StringName]:
	return ORDERS.values()


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	var settlers: Settlers = state.settlers.get(order.target_id)
	if settlers == null or settlers.owner_id != player_id:
		return "Ces colons ne sont pas à vous"
	if settlers.is_building():
		return "Ces colons travaillent déjà"
	var building: int = ORDERS.find_key(order.type)
	if building not in Building.of_faction(state.players[player_id].faction):
		return "Un autre camp est seul à construire ce bâtiment"
	var port: Port = state.ports[settlers.port_id]
	if Building.is_barracks(building) and Barracks.is_in(port):
		return "Ce port a déjà une caserne"
	if Building.is_lighthouse(building) and Lighthouse.is_in(port):
		return "Ce port a déjà un phare"
	var limit: int = state.balance.building_limit(building)
	var count: int = port.buildings.count(building)
	if count >= limit:
		return "Ce port a déjà ce bâtiment" if limit == 1 else "Ce port a déjà ses %d %ss" % [
			limit, Building.NAMES[building].to_lower()
		]
	for other: Settlers in state.settlers_of(port):
		count += int(other.building == building)
	if count >= limit:
		return "Ce bâtiment est déjà en chantier"
	var refusal: String = Cost.refusal(
		state.balance, state.ports_of(player_id), _cost(state, player_id, building),
		building == Building.SAWMILL
	)
	if not refusal.is_empty():
		return refusal
	return BuildingGround.rejection_for(
		state.balance, state.map, state.felled, port.position,
		port.taken_places(state.settlers_of(port)), building, _place_for(state, port, building, order)
	)


func apply_order(state: Match, player_id: int, order: Order) -> void:
	var settlers: Settlers = state.settlers[order.target_id]
	settlers.building = ORDERS.find_key(order.type)
	settlers.building_place = _place_for(
		state, state.ports[settlers.port_id], settlers.building, order
	)
	settlers.building_turn = (
		maxi(order.goods, 0) % Building.TURNS if Building.can_turn(settlers.building) else 0
	)
	settlers.building_time_left = state.balance.building_time_of(player_id, settlers.building)
	settlers.turn_back()
	Cost.pay(
		state.balance, state.ports_of(player_id, settlers.port_id),
		_cost(state, player_id, settlers.building)
	)
	_note_sawmills(state)


func tick(state: Match, delta: float) -> void:
	for settlers: Settlers in state.settlers.values():
		if settlers.building == Building.NONE or settlers.is_away():
			continue
		if work(state, settlers, delta):
			state.ports[settlers.port_id].add_building(
				settlers.building, settlers.building_place, settlers.building_turn
			)
			settlers.building = Building.NONE
	_note_sawmills(state)


## Un chantier perdu ne compte plus.
func _note_sawmills(state: Match) -> void:
	for port: Port in state.ports.values():
		port.is_awaiting_sawmill = state.settlers_of(port).any(
			func(unit: Settlers) -> bool: return unit.building == Building.SAWMILL
		)


## Va jusqu'à l'ouvrage et y travaille. Vrai une fois le travail fini.
static func work(state: Match, settlers: Settlers, delta: float) -> bool:
	var home: Vector2 = state.ports[settlers.port_id].position
	var site: Vector2 = settlers.building_place.move_toward(home, state.balance.building_radius)
	if not settlers.walk_to(site, state.balance.settlers_speed * delta):
		return false
	settlers.is_working = true
	settlers.work_goods = Goods.NONE
	settlers.work_place = settlers.building_place
	settlers.building_time_left = maxf(settlers.building_time_left - delta, 0.0)
	return settlers.building_time_left <= TIME_MARGIN


func _place_for(state: Match, port: Port, building: int, order: Order) -> Vector2:
	if PortExtension.is_extension(building):
		return PortExtension.place_of(state.map, port.position, building)
	return order.target


func _cost(state: Match, player_id: int, building: int) -> Dictionary[int, int]:
	return Cost.for_faction(
		state.balance.building_cost(building), state.players[player_id].faction
	)
