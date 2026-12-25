class_name OpeningSystem
extends GameSystem
## Un gisement est d'abord sauvage. Les colons envoyés y récolter bâtissent son
## exploitation, contre des ressources, puis la récolte commence. Le bois n'en a
## pas besoin : il vient des arbres.


## Vrai si récolter cette ressource demande d'abord de bâtir. `settlers` : ceux du port.
static func is_needed(port: Port, settlers: Array[Settlers], goods: int) -> bool:
	return is_wild(port, goods) and not settlers.any(
		func(unit: Settlers) -> bool: return unit.is_opening and unit.opening_goods == goods
	)


static func is_wild(port: Port, goods: int) -> bool:
	return goods != Goods.WOOD and goods in port.harvestable and goods not in port.opened


## Raison du refus d'envoyer ces colons récolter, ou "".
static func rejection_to_open(state: Match, settlers: Settlers, goods: int) -> String:
	var port: Port = state.ports[settlers.port_id]
	if not is_needed(port, state.settlers_of(port), goods):
		return ""
	if settlers.is_building():
		return "Ces colons travaillent déjà"
	var lacking: Dictionary[int, int] = Cost.missing(
		state.ports_of(settlers.owner_id), state.balance.opening_cost
	)
	if lacking.is_empty():
		return ""
	return "%s à bâtir : il manque %s" % [Deposit.EXPLOITATIONS[goods], Cost.text(lacking)]


## Lance le chantier s'il en faut un. L'ordre a déjà été accepté.
static func open(state: Match, settlers: Settlers, goods: int) -> void:
	var port: Port = state.ports[settlers.port_id]
	if not is_needed(port, state.settlers_of(port), goods):
		return
	Cost.take(state.ports_of(settlers.owner_id, port.id), state.balance.opening_cost)
	settlers.is_opening = true
	settlers.opening_goods = goods
	settlers.building_place = state.map.deposit_for(
		port.position, state.balance.harvest_range, goods
	).position
	settlers.building_time_left = state.balance.opening_time


func tick(state: Match, delta: float) -> void:
	for settlers: Settlers in state.settlers.values():
		if not settlers.is_opening or settlers.is_travelling():
			continue
		if BuildingSystem.work(state, settlers, delta):
			state.ports[settlers.port_id].opened.append(settlers.opening_goods)
			settlers.is_opening = false
