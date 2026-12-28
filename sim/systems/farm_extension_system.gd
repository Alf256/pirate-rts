class_name FarmExtensionSystem
extends GameSystem
## Un port ajoute une extension à une de ses exploitations (`FarmExtension`), puis l'améliore,
## contre des ressources que ses charrettes y portent. Leur niveau ne dépend pas de celui de
## la maison. L'extension garde l'effet de son niveau pendant les travaux.

## La cible est le port. La ressource est celle du gisement exploité ; sans elle, le point est
## la place de la scierie ou de la cabane de pêcheur. Le texte donne la place choisie pour une
## extension à bâtir (`ExtensionSpot.to_text`) ; sans lui, elle va à sa place habituelle.
const EXTEND_RESERVE: StringName = &"extend_reserve"
const EXTEND_MILL: StringName = &"extend_mill"
const EXTEND_BAKERY: StringName = &"extend_bakery"
const EXTEND_INDIGO: StringName = &"extend_indigo_works"
const EXTEND_SAW: StringName = &"extend_water_saw"
const EXTEND_NURSERY: StringName = &"extend_nursery"
const EXTEND_SCHOOL: StringName = &"extend_school"
const EXTEND_CARPENTRY: StringName = &"extend_carpentry"
const EXTEND_RUNNERS: StringName = &"extend_runners"
const EXTENSIONS: Dictionary[StringName, int] = {
	EXTEND_RESERVE: FarmExtension.RESERVE, EXTEND_MILL: FarmExtension.MILL,
	EXTEND_BAKERY: FarmExtension.BAKERY,
	EXTEND_INDIGO: FarmExtension.INDIGO_WORKS,
	EXTEND_SAW: FarmExtension.WATER_SAW, EXTEND_NURSERY: FarmExtension.NURSERY,
	EXTEND_SCHOOL: FarmExtension.SCHOOL, EXTEND_CARPENTRY: FarmExtension.CARPENTRY,
	EXTEND_RUNNERS: FarmExtension.RUNNERS,
}
## Pourquoi cette exploitation ne peut pas l'avoir.
const MISPLACED: Dictionary[int, String] = {
	FarmExtension.MILL: "Un moulin moud le grain : il lui faut des champs",
	FarmExtension.BAKERY: "Seule une ferme peut avoir une boulangerie",
	FarmExtension.INDIGO_WORKS: "Seule une carrière peut avoir une indigoterie",
	FarmExtension.WATER_SAW: "Seule une scierie peut avoir une scie à eau",
	FarmExtension.NURSERY: "Seule une scierie peut avoir une pépinière",
	FarmExtension.SCHOOL: "Seule une cabane de pêcheur peut avoir une école des mousses",
	FarmExtension.CARPENTRY: "Seule une scierie peut avoir une charpenterie fine",
	FarmExtension.RUNNERS: "Seul un camp de trappeurs peut avoir des coureurs des bois",
}

## Pourquoi ce camp ne sait pas la bâtir.
const FOREIGN: Dictionary[int, String] = {
	FarmExtension.MILL: "Seuls les Français savent bâtir un moulin",
	FarmExtension.WATER_SAW: "Les Français n'ont pas de scie à eau",
	FarmExtension.NURSERY: "Les Français n'ont pas de pépinière",
	FarmExtension.BAKERY: "Seuls les Français savent tenir une boulangerie",
	FarmExtension.INDIGO_WORKS: "Seuls les Français savent faire l'indigo",
	FarmExtension.SCHOOL: "Seuls les Français savent tenir une école des mousses",
	FarmExtension.CARPENTRY: "Seuls les Français savent faire de la charpenterie fine",
	FarmExtension.RUNNERS: "Seuls les Français ont des coureurs des bois",
}
const NEEDS_MILL: String = "Il faut d'abord un moulin dans cette ferme"


static func foreign_text(faction: int, extension: int) -> String:
	return UpgradeSystem.PLAIN if faction == Faction.ISLANDER else FOREIGN[extension]


static func needs_skill(extension: int) -> String:
	return "Il faut la compétence « %s »" % (
		Balance.skill_list[FarmExtension.UNLOCKED[extension]].title
	)


static func farm_order(type: StringName, port_id: int, goods: int) -> Order:
	var order: Order = Order.create(type, [], Vector2.ZERO, port_id)
	order.goods = goods
	return order


static func building_order(type: StringName, port_id: int, place: Vector2) -> Order:
	return Order.create(type, [], place, port_id)


## Le même ordre, avec la place choisie par le joueur.
static func at(order: Order, place: Vector2, turn: int = 0) -> Order:
	order.text = ExtensionSpot.create(EXTENSIONS[order.type], Vector2.ZERO, place, turn).to_text()
	return order


func order_types() -> Array[StringName]:
	return EXTENSIONS.keys()


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	var port: Port = state.ports.get(order.target_id)
	if port == null or port.owner_id != player_id:
		return "Ce port n'est pas à vous"
	var index: int = _index(port, order)
	if order.goods != Goods.NONE:
		if order.goods not in port.opened or order.goods not in port.harvestable:
			return "Ce port n'a pas cette exploitation"
	elif index < 0 or not Building.is_exploitation(port.buildings[index]):
		return "Il n'y a pas d'exploitation de ce port ici"
	var extension: int = EXTENSIONS[order.type]
	if not FarmExtension.is_allowed(extension, _goods(port, order), index):
		return MISPLACED[extension]
	if not FarmExtension.is_known_by(state.players[player_id].faction, extension):
		return foreign_text(state.players[player_id].faction, extension)
	if not FarmExtension.is_unlocked(state.balance, player_id, extension):
		return needs_skill(extension)
	if not FarmExtension.is_ready_for(port, extension, _goods(port, order), index):
		return NEEDS_MILL
	var level: int = FarmExtension.level_of(port, extension, _goods(port, order), index)
	if level >= Balance.MAX_LEVEL:
		return "Niveau maximum atteint"
	var sites: Array[Worksite] = state.worksites_of(port)
	if (
		WorksiteSystem.is_farm_under_way(sites, order.goods) if index < 0
		else WorksiteSystem.is_under_way(sites, order.target)
	):
		return "Des travaux y sont déjà en cours"
	var refusal: String = Credit.refusal(state.balance, port, _cost(state, port, level))
	if not refusal.is_empty():
		return refusal
	var domain: FarmDomain = domain_of(state, port, order)
	if domain.has(extension) or level > 0:
		return ""
	var spot: ExtensionSpot = _spot(domain, order)
	if spot == null:
		return "Cette place n'existe pas"
	refusal = ExtensionGround.rejection_for(state.balance, state.map, port, sites, domain, spot)
	if refusal.is_empty() and not RoadSystem.can_pass(
		state, port, _door(state, port, order), Vector3(
			spot.place.x, spot.place.y, spot.radius() * Doorway.WALL
		)
	):
		return "La charrette ne pourrait plus passer"
	return refusal


## Le domaine de l'exploitation que vise cet ordre.
static func domain_of(state: Match, port: Port, order: Order) -> FarmDomain:
	var sites: Array[Worksite] = state.worksites_of(port)
	if order.goods != Goods.NONE:
		return FarmDomain.of_farm(
			state.balance, state.map, port, sites, _deposit(state, port, order.goods)
		)
	return FarmDomain.of_building(
		state.balance, state.map, port, sites, port.building_at(order.target)
	)


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	var port: Port = state.ports[order.target_id]
	var extension: int = EXTENSIONS[order.type]
	var level: int = FarmExtension.level_of(
		port, extension, _goods(port, order), _index(port, order)
	)
	var domain: FarmDomain = domain_of(state, port, order)
	var spot: ExtensionSpot = domain.spot_of(extension)
	if spot == null:
		spot = _spot(domain, order)
		Woodcutting.fell(
			state, ExtensionGround.trees_on(state.map, state.felled, domain, spot), true
		)
	var site: Worksite = Worksite.create(
		Worksite.Kind.EXTENSION, order.target if order.goods == Goods.NONE else spot.place,
		state.balance.work_time_of(port, state.balance.extension_time(level))
	)
	site.extension = extension
	site.spot = spot
	if order.goods != Goods.NONE:
		site.goods = order.goods
		site.road_end = _deposit(state, port, order.goods).position
	WorksiteSystem.start(state, port, site, _cost(state, port, level))


func tick(state: Match, _delta: float) -> void:
	for site: Worksite in WorksiteSystem.finish(state, Worksite.Kind.EXTENSION):
		var port: Port = state.ports[site.port_id]
		if site.spot not in port.extension_spots:
			port.extension_spots.append(site.spot)
		if site.extension == FarmExtension.MILL:
			port.mill_level += 1
		elif site.extension == FarmExtension.BAKERY:
			port.bakery_level += 1
		elif site.extension == FarmExtension.INDIGO_WORKS:
			port.indigo_level += 1
		elif site.extension == FarmExtension.RUNNERS:
			port.runners_level += 1
		elif site.extension == FarmExtension.WATER_SAW:
			port.building_saws[port.building_at(site.place)] += 1
		elif site.extension == FarmExtension.NURSERY:
			port.building_nurseries[port.building_at(site.place)] += 1
		elif site.extension == FarmExtension.SCHOOL:
			port.building_schools[port.building_at(site.place)] += 1
		elif site.extension == FarmExtension.CARPENTRY:
			port.building_carpentries[port.building_at(site.place)] += 1
		elif site.goods != Goods.NONE:
			port.reserve_levels[site.goods] = port.reserve_levels.get(site.goods, 0) + 1
		else:
			port.building_reserves[port.building_at(site.place)] += 1


## Rang du bâtiment visé, ou -1 pour un gisement.
func _index(port: Port, order: Order) -> int:
	return -1 if order.goods != Goods.NONE else port.building_at(order.target)


## Ce que donne l'exploitation visée.
func _goods(port: Port, order: Order) -> int:
	if order.goods != Goods.NONE:
		return order.goods
	return Building.HARVESTS[port.buildings[port.building_at(order.target)]]


## La place choisie, ou l'habituelle. Null si l'ordre est mal formé.
func _spot(domain: FarmDomain, order: Order) -> ExtensionSpot:
	var extension: int = EXTENSIONS[order.type]
	if order.text.is_empty():
		return ExtensionSpot.create(extension, domain.home, domain.usual_place(extension))
	return ExtensionSpot.from_text(order.text, extension, domain.home)


## Par où la charrette de cette exploitation entre.
func _door(state: Match, port: Port, order: Order) -> Array[Doorway]:
	if order.goods != Goods.NONE:
		return Doorway.of_deposit(state.map, _deposit(state, port, order.goods), port.position)
	return Doorway.of_building(state.map, port, port.building_at(order.target), state.balance)


static func _deposit(state: Match, port: Port, goods: int) -> Deposit:
	return state.map.deposit_for(port.position, state.balance.harvest_range, goods)


func _cost(state: Match, port: Port, level: int) -> Dictionary[int, int]:
	return Cost.for_faction(
		state.balance.extension_cost(level), state.players[port.owner_id].faction
	)
