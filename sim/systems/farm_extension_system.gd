class_name FarmExtensionSystem
extends GameSystem
## Un port ajoute une extension à une de ses exploitations (`FarmExtension`), puis l'améliore,
## contre des ressources que ses charrettes y portent. Leur niveau ne dépend pas de celui de
## la maison. L'extension garde l'effet de son niveau pendant les travaux.

## La cible est le port. La ressource est celle du gisement exploité ; sans elle, le point est
## la place de la scierie ou de la cabane de pêcheur.
const EXTEND_RESERVE: StringName = &"extend_reserve"
const EXTEND_MILL: StringName = &"extend_mill"
const EXTEND_BAKERY: StringName = &"extend_bakery"
const EXTEND_INDIGO: StringName = &"extend_indigo_works"
const EXTEND_SAW: StringName = &"extend_water_saw"
const EXTEND_NURSERY: StringName = &"extend_nursery"
const EXTENSIONS: Dictionary[StringName, int] = {
	EXTEND_RESERVE: FarmExtension.RESERVE, EXTEND_MILL: FarmExtension.MILL,
	EXTEND_BAKERY: FarmExtension.BAKERY,
	EXTEND_INDIGO: FarmExtension.INDIGO_WORKS,
	EXTEND_SAW: FarmExtension.WATER_SAW, EXTEND_NURSERY: FarmExtension.NURSERY,
}
## Pourquoi cette exploitation ne peut pas l'avoir.
const MISPLACED: Dictionary[int, String] = {
	FarmExtension.MILL: "Seul un champ peut avoir un moulin",
	FarmExtension.BAKERY: "Seul un champ peut avoir une boulangerie",
	FarmExtension.INDIGO_WORKS: "Seule une carrière peut avoir une indigoterie",
	FarmExtension.WATER_SAW: "Seule une scierie peut avoir une scie à eau",
	FarmExtension.NURSERY: "Seule une scierie peut avoir une pépinière",
}

## Pourquoi ce camp ne sait pas la bâtir.
const FOREIGN: Dictionary[int, String] = {
	FarmExtension.BAKERY: "Seuls les Français savent tenir une boulangerie",
	FarmExtension.INDIGO_WORKS: "Seuls les Français savent faire l'indigo",
}
const NEEDS_MILL: String = "Il faut d'abord un moulin dans ce champ"


static func farm_order(type: StringName, port_id: int, goods: int) -> Order:
	var order: Order = Order.create(type, [], Vector2.ZERO, port_id)
	order.goods = goods
	return order


static func building_order(type: StringName, port_id: int, place: Vector2) -> Order:
	return Order.create(type, [], place, port_id)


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
		return FOREIGN[extension]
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
	return Cost.refusal(state.balance, port, _cost(state, port, level))


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	var port: Port = state.ports[order.target_id]
	var extension: int = EXTENSIONS[order.type]
	var level: int = FarmExtension.level_of(
		port, extension, _goods(port, order), _index(port, order)
	)
	var site: Worksite = Worksite.create(
		Worksite.Kind.EXTENSION, _place(state, port, order),
		state.balance.work_time_of(port, state.balance.extension_time(level))
	)
	site.extension = extension
	if order.goods != Goods.NONE:
		site.goods = order.goods
		site.road_end = _deposit(state, port, order.goods).position
	WorksiteSystem.start(state, port, site, _cost(state, port, level))


func tick(state: Match, _delta: float) -> void:
	for site: Worksite in WorksiteSystem.finish(state, Worksite.Kind.EXTENSION):
		var port: Port = state.ports[site.port_id]
		if site.extension == FarmExtension.MILL:
			port.mill_level += 1
		elif site.extension == FarmExtension.BAKERY:
			port.bakery_level += 1
		elif site.extension == FarmExtension.INDIGO_WORKS:
			port.indigo_level += 1
		elif site.extension == FarmExtension.WATER_SAW:
			port.building_saws[port.building_at(site.place)] += 1
		elif site.extension == FarmExtension.NURSERY:
			port.building_nurseries[port.building_at(site.place)] += 1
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


## Celle du moulin, de la boulangerie ou de l'indigoterie, ou de la maison dont la réserve partage la cour.
func _place(state: Match, port: Port, order: Order) -> Vector2:
	if order.goods == Goods.NONE:
		return order.target
	var deposit: Deposit = _deposit(state, port, order.goods)
	match order.type:
		EXTEND_RESERVE:
			return state.map.farmhouse_place(deposit)
		EXTEND_BAKERY:
			return state.map.bakery_place(deposit)
	return state.map.mill_place(deposit)


func _deposit(state: Match, port: Port, goods: int) -> Deposit:
	return state.map.deposit_for(port.position, state.balance.harvest_range, goods)


func _cost(state: Match, port: Port, level: int) -> Dictionary[int, int]:
	return Cost.for_faction(
		state.balance.extension_cost(level), state.players[port.owner_id].faction
	)
