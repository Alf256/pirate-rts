class_name BuildingSystem
extends GameSystem
## Un port construit un bâtiment à la place choisie par le joueur : ses charrettes y portent
## les ressources. Une extension du port n'a qu'une place, que le joueur ne choisit pas.
## L'effet commence à la fin du chantier. Les arbres qui s'y trouvent tombent sans donner
## de bois.

## Un type d'ordre par bâtiment. La cible est le port.
const ORDERS: Dictionary[int, StringName] = {
	Building.WAREHOUSE: &"build_warehouse",
	Building.SHIPYARD: &"build_shipyard",
	Building.TOWER: &"build_tower",
	Building.DISTILLERY: &"build_distillery",
	Building.CLOTH_WORKSHOP: &"build_cloth_workshop",
	Building.POWDER_MILL: &"build_powder_mill",
	Building.FUR_HOUSE: &"build_fur_house",
	Building.MISSION: &"build_mission",
	Building.TAVERN: &"build_tavern",
	Building.FORT: &"build_fort",
	Building.TRADING_POST: &"build_trading_post",
	Building.ROYAL_ARSENAL: &"build_royal_arsenal",
	Building.MINT: &"build_mint",
	Building.WRECKERS_LIGHT: &"build_wreckers_light",
	Building.LIGHTHOUSE: &"build_lighthouse",
	Building.SAWMILL: &"build_sawmill",
	Building.SMUGGLERS_POST: &"build_smugglers_post",
	Building.FISHING_HUT: &"build_fishing_hut",
}
const FOREIGN: String = "Un autre camp est seul à construire ce bâtiment"


## `turn` : crans dont le bâtiment est tourné.
static func build_order(port_id: int, building: int, place: Vector2, turn: int = 0) -> Order:
	var order: Order = Order.create(ORDERS[building], [], place, port_id)
	order.goods = turn
	return order


func order_types() -> Array[StringName]:
	return ORDERS.values()


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	var port: Port = state.ports.get(order.target_id)
	if port == null or port.owner_id != player_id:
		return "Ce port n'est pas à vous"
	var building: int = ORDERS.find_key(order.type)
	var faction: int = state.players[player_id].faction
	if Building.UNIQUE.get(building, faction) != faction:
		return FOREIGN
	if not Building.is_unlocked(state.balance, player_id, building):
		return "Il faut la compétence « %s »" % (
			Balance.skill_list[Building.UNLOCKED[building]].title
		)
	if building not in Building.of_player(state.balance, player_id, faction):
		return FOREIGN
	if Building.is_lighthouse(building) and Lighthouse.is_in(port):
		return "Ce port a déjà un phare"
	var limit: int = state.balance.building_limit(building)
	var count: int = port.buildings.count(building)
	if count >= limit:
		return "Ce port a déjà ce bâtiment" if limit == 1 else "Ce port a déjà ses %d %ss" % [
			limit, Building.NAMES[building].to_lower()
		]
	var sites: Array[Worksite] = state.worksites_of(port)
	if count + sites_for(sites, building) >= limit:
		return "Ce bâtiment est déjà en chantier"
	var is_village: bool = Barracks.is_village_of(state.balance, player_id)
	var refusal: String = Credit.refusal(
		state.balance, port, _cost(state, player_id, building),
		building == Building.SAWMILL
	)
	if not refusal.is_empty():
		return refusal
	refusal = BuildingGround.rejection_for(
		state.balance, state.map, state.felled, port.position,
		BuildingGround.taken_by(state.map, port, sites), building,
		_place_for(state, port, building, order), _turn_of(building, order), is_village
	)
	if not refusal.is_empty():
		return refusal
	# La place d'une extension est imposée : le port y accède de toute façon.
	if PortExtension.is_extension(building, is_village):
		return _refusal_of_town(state, port, building)
	refusal = BuildingGround.refusal_of_farms(state.balance, state.map, port, sites, order.target)
	if not refusal.is_empty():
		return refusal
	if not RoadSystem.can_reach(state, port, building, order.target, _turn_of(building, order)):
		return "%s %s ne peut aller du port à cette place" % [
			"Aucun" if is_village else "Aucune", Cart.title(state.players[player_id].faction)
		]
	return ""


## Un village pris a pu bâtir là où un autre port garde la place de cette extension.
func _refusal_of_town(state: Match, port: Port, building: int) -> String:
	var plan: PortPlan = state.map.port_plan(port.position)
	for index: int in port.buildings.size():
		var place: Vector2 = port.building_places[index]
		if PortExtension.is_extension(port.buildings[index]) and (
			port.buildings[index] != Building.WAREHOUSE
			or PortExtension.wing_at(state.map, Building.WAREHOUSE, place) != null
		):
			continue
		if plan.hinders(building, place, state.balance.building_radius):
			return "Un bâtiment du village occupe cette place"
	return ""


## Chantiers de ce bâtiment parmi ces travaux.
static func sites_for(sites: Array[Worksite], building: int) -> int:
	return sites.filter(func(site: Worksite) -> bool:
		return site.kind == Worksite.Kind.BUILDING and site.building == building
	).size()


func apply_order(state: Match, player_id: int, order: Order) -> void:
	var port: Port = state.ports[order.target_id]
	var building: int = ORDERS.find_key(order.type)
	var site: Worksite = Worksite.create(
		Worksite.Kind.BUILDING, _place_for(state, port, building, order),
		state.balance.building_time_of(port, building)
	)
	site.building = building
	site.turn = _turn_of(building, order)
	WorksiteSystem.start(state, port, site, _cost(state, player_id, building))
	Woodcutting.fell(state, BuildingGround.trees_on(
		state.balance, state.map, state.felled, building, site.place
	))
	_note_sawmills(state)


func setup(state: Match, _config: MatchConfig) -> void:
	_note_sawmills(state)


func tick(state: Match, _delta: float) -> void:
	for site: Worksite in WorksiteSystem.finish(state, Worksite.Kind.BUILDING):
		state.ports[site.port_id].add_building(site.building, site.place, site.turn)
	_note_sawmills(state)


## La plus ancienne colonie d'un joueur sans scierie ni chantier de scierie garde son bois. Un
## chantier perdu ne compte plus.
func _note_sawmills(state: Match) -> void:
	for player_id: int in state.players:
		var ports: Array[Port] = state.ports_of(player_id)
		var has_sawmill: bool = ports.any(func(port: Port) -> bool:
			return port.has_building(Building.SAWMILL) or (
				sites_for(state.worksites_of(port), Building.SAWMILL) > 0
			)
		)
		for port: Port in ports:
			port.is_keeping_wood = port == ports[0] and not has_sawmill


func _turn_of(building: int, order: Order) -> int:
	return maxi(order.goods, 0) % Building.TURNS if Building.can_turn(building) else 0


func _place_for(state: Match, port: Port, building: int, order: Order) -> Vector2:
	if PortExtension.is_extension(
		building, Barracks.is_village_of(state.balance, port.owner_id)
	):
		return PortExtension.place_of(state.map, port.position, building)
	return order.target


func _cost(state: Match, player_id: int, building: int) -> Dictionary[int, int]:
	return Cost.for_faction(
		state.balance.building_cost(building), state.players[player_id].faction
	)
