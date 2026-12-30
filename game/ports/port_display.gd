class_name PortDisplay
extends Node3D
## Affiche les ports de la vue reçue.

## Un bâtiment occupe maintenant cette place.
signal ground_taken(center: Vector2, radius: float)
## Le sol doit être aplani à ces places, les seules bâties par ce port.
signal town_changed(port_id: int, places: PackedVector2Array, levels: Dictionary[Vector2, Vector2])

const PORT_SCENE: PackedScene = preload("res://game/ports/port_node.tscn")
## Autour du milieu d'une aile, l'herbe et les cailloux disparaissent jusque-là.
const WING_CLEARING: float = 5.0
## Autour de chaque point du champ de blé (`FarmYard.wheat_ground`), dans la clôture.
const WHEAT_ROOM: float = 2.6

var _map: SeaMap = SeaMap.open_sea()
var _ground: Callable
var _nodes: Dictionary[int, PortNode] = {}
var _own_ids: Array[int] = []
## Places bâties ou en chantier de chaque port.
var _towns: Dictionary[int, PackedVector2Array] = {}
## Camp montré pour chaque port.
var _owners: Dictionary[int, int] = {}
## Places d'extensions où plus rien ne pousse.
var _cleared: Dictionary[Vector2, bool] = {}
var _selected_id: int = 0
var _opened_id: int = 0

## `ground` donne la hauteur du sol en un point de la carte.
func setup(map: SeaMap, ground: Callable) -> void:
	_map = map
	_ground = ground


func show_view(view: PlayerView) -> void:
	var balance: Balance = view.balance()
	for port: Port in view.ports.values():
		var faction: int = view.players[port.owner_id].faction
		if _nodes.has(port.id) and not _still_shows(port):
			_remove(port.id)
		if not _nodes.has(port.id):
			var node: PortNode = PORT_SCENE.instantiate()
			node.position = MapSpace.to_scene(port.position)
			add_child(node)
			node.face(_map.seaward(port.position), _ground)
			node.set_faction(faction)
			node.set_enemy(port.owner_id != view.player_id)
			_nodes[port.id] = node
			_owners[port.id] = port.owner_id
			if port.owner_id == view.player_id:
				_own_ids.append(port.id)
				node.show_selected(port.id == _selected_id)
				node.show_signs(port.id != _opened_id)
		_nodes[port.id].show_level(port.level)
		_show_buildings(port, view.worksites_of(port.id), balance)
		_nodes[port.id].show_guns(PortGun.all_of(_map, port, balance))
		_nodes[port.id].show_light_out(port.is_light_out)
		if port.is_feasting() != _nodes[port.id].is_feast_shown():
			_nodes[port.id].show_feast(
				port.is_feasting(),
				Feast.place_near(_map, port, _ground) if port.is_feasting() else Vector2.INF
			)
		_nodes[port.id].show_capture(port.capturer_id, port.capture_time_left)
		if port.owner_id == view.player_id:
			_nodes[port.id].show_stockpile(port)
			_nodes[port.id].show_traveller(view.players[port.owner_id].quests.any(
				func(quest: Quest) -> bool:
					return quest.port_id == port.id and not quest.is_accepted
			))
			var porters: Porters = view.porters_for(port, Building.SHIPYARD)
			_show_construction(
				_nodes[port.id], port, porters != null and porters.is_supplying()
			)


## Faux si le port a changé de camp ou perdu un bâtiment : on le remonte alors en entier.
func _still_shows(port: Port) -> bool:
	return (
		_owners[port.id] == port.owner_id
		and _nodes[port.id].building_places()
			== port.building_places.slice(0, _nodes[port.id].building_count())
	)


func _remove(port_id: int) -> void:
	_nodes[port_id].queue_free()
	_nodes.erase(port_id)
	_own_ids.erase(port_id)


func _show_buildings(port: Port, sites: Array[Worksite], balance: Balance) -> void:
	var node: PortNode = _nodes[port.id]
	_level_town(port, sites, balance)
	for index: int in range(node.building_count(), port.buildings.size()):
		var building: int = port.buildings[index]
		var place: Vector2 = port.building_places[index]
		node.add_building(building, place, building_yaw(
			_map, building, place, port.building_turns[index]
		), _wing_at(building, place))
		_clear(port, building, place, balance)
	var risen: Array[Worksite] = _new_extensions(port, sites)
	for index: int in port.buildings.size():
		node.show_building_level(index, port.building_levels[index])
		if Building.is_exploitation(port.buildings[index]):
			node.show_domain(
				index, FarmDomain.of_building(balance, _map, port, sites, index), port.roads
			)
			node.show_reserve(index, port.building_reserves[index])
			node.show_sawmill_extensions(
				index, port.building_saws[index], port.building_nurseries[index]
			)
			node.show_school(index, port.building_schools[index])
			node.show_carpentry(index, port.building_carpentries[index])
		node.show_stopped(index, port.is_stopped(index))
		node.show_solidity(
			index, 1.0 - port.damage_of(index) / port.solidity_of(balance, index)
		)
	if port.has_grand_fort:
		node.show_grand_fort()
	var standing: Array[int] = []
	for site: Worksite in sites:
		if site.kind != Worksite.Kind.BUILDING:
			continue
		standing.append(site.id)
		if not node.has_worksite(site.id):
			node.add_worksite(site.id, site.building, site.place, building_yaw(
				_map, site.building, site.place, site.turn
			), _wing_at(site.building, site.place))
			_clear(port, site.building, site.place, balance)
		node.show_worksite(site.id, site.progress())
	for site: Worksite in risen:
		standing.append(site.id)
		if not node.has_worksite(site.id):
			node.add_extension_site(site.id, port.building_at(site.place), site.extension)
		node.show_worksite(site.id, site.progress())
	for site: Worksite in sites:
		if site.goods != Goods.NONE or site in risen or site.kind not in [
			Worksite.Kind.UPGRADE, Worksite.Kind.EXTENSION
		]:
			continue
		standing.append(site.id)
		if not node.has_worksite(site.id):
			var index: int = port.building_at(site.place)
			node.add_upgrade_site(site.id, index, site.extension, _level_under(port, site, index))
		node.show_worksite(site.id, site.progress())
	node.keep_worksites(standing)
	node.show_walls(_map.port_plan(port.position))


## Les extensions qui se bâtissent sur une scierie ou une cabane de pêcheur. Celle qui existe
## déjà garde son modèle pendant qu'on l'améliore.
func _new_extensions(port: Port, sites: Array[Worksite]) -> Array[Worksite]:
	return sites.filter(func(site: Worksite) -> bool:
		if site.kind != Worksite.Kind.EXTENSION or site.goods != Goods.NONE:
			return false
		var index: int = port.building_at(site.place)
		return index >= 0 and FarmExtension.level_of(
			port, site.extension, Building.HARVESTS[port.buildings[index]], index
		) == 0
	)


## Le niveau de ce que ces travaux améliorent, tant qu'ils durent.
func _level_under(port: Port, site: Worksite, index: int) -> int:
	if index < 0 or site.extension == FarmExtension.NONE:
		return 1
	return FarmExtension.level_of(
		port, site.extension, Building.HARVESTS[port.buildings[index]], index
	)


## Rien ne pousse plus là où l'on bâtit. Une aile du port dépasse la place d'un bâtiment.
func _clear(port: Port, building: int, place: Vector2, balance: Balance) -> void:
	var wing: PortWing = _wing_at(building, place)
	if wing == null:
		ground_taken.emit(place, (
			SawmillYard.RADIUS if building == Building.SAWMILL else balance.radius_of(building)
		))
		return
	for point: Vector2 in wing.spine():
		ground_taken.emit(point, WING_CLEARING)


## L'aile que ce bâtiment ajoute au port, ou null.
func _wing_at(building: int, place: Vector2) -> PortWing:
	return PortExtension.wing_at(_map, building, place)


## À faire avant de poser les modèles sur le sol. Une aile aplanit la plage tout du long.
func _level_town(port: Port, sites: Array[Worksite], balance: Balance) -> void:
	var places: PackedVector2Array = []
	var levels: Dictionary[Vector2, Vector2] = {}
	for index: int in port.buildings.size():
		places.append_array(_ground_of(port, port.buildings[index], port.building_places[index]))
		if port.buildings[index] == Building.SAWMILL:
			_level_yard(port.building_places[index], port.building_turns[index], places, levels)
	for goods: int in port.opened:
		var deposit: Deposit = _map.deposit_for(port.position, balance.harvest_range, goods)
		places.append(_map.farmhouse_place(deposit))
		if _map.farm_yard(deposit).has_wheat and FarmDomain.of_farm(
			balance, _map, port, sites, deposit
		).has(FarmExtension.MILL):
			for spot: Vector2 in _map.farm_yard(deposit).wheat_ground():
				places.append(spot)
				levels[spot] = deposit.position
				# L'herbe ne pousse plus entre les sillons du blé.
				if spot not in _cleared:
					_cleared[spot] = true
					ground_taken.emit(spot, WHEAT_ROOM)
	for domain: FarmDomain in FarmDomain.extended_in(balance, _map, port, sites):
		for spot: ExtensionSpot in domain.spots:
			if spot.place not in places:
				places.append(spot.place)
				if spot.place not in _cleared:
					_cleared[spot.place] = true
					ground_taken.emit(spot.place, spot.radius())
	for site: Worksite in sites:
		if site.kind == Worksite.Kind.BUILDING and site.place not in port.building_places:
			places.append_array(_ground_of(port, site.building, site.place))
			if site.building == Building.SAWMILL:
				_level_yard(site.place, site.turn, places, levels)
	if _towns.get(port.id, PackedVector2Array()) != places:
		_towns[port.id] = places
		town_changed.emit(port.id, places, levels)


## Tout le domaine d'une scierie est à la hauteur de sa halle.
func _level_yard(
	place: Vector2, turn: int, places: PackedVector2Array, levels: Dictionary[Vector2, Vector2]
) -> void:
	for side: Vector2 in SawmillYard.sides(
		place, Doorway.heading_of(_map, Building.SAWMILL, place, turn)
	):
		places.append(side)
		levels[side] = place


func _ground_of(port: Port, building: int, place: Vector2) -> PackedVector2Array:
	if building == Building.FORT:
		return _map.port_plan(port.position).citadel_ground()
	var wing: PortWing = _wing_at(building, place)
	return PackedVector2Array([place]) if wing == null else wing.spine()


func _show_construction(node: PortNode, port: Port, is_awaited: bool) -> void:
	var is_new: bool = node.slip() == null
	node.show_construction(_map, port, is_awaited)
	if is_new and node.slip() != null:
		ground_taken.emit(MapSpace.to_map(node.slip().global_position), Slipway.HALF_LENGTH)


## Orientation d'un bâtiment : sa façade et ses gens font face au joueur, puis les crans du
## joueur. Une aile du port est tournée comme lui.
static func building_yaw(map: SeaMap, building: int, place: Vector2, turn: int = 0) -> float:
	return MapSpace.to_yaw(Doorway.heading_of(map, building, place, turn))


## 0 : aucun port sélectionné.
func show_selected(selected_id: int) -> void:
	_selected_id = selected_id
	for port_id: int in _own_ids:
		_nodes[port_id].show_selected(port_id == selected_id)


## Port dont le menu est ouvert, ou 0.
func show_opened(opened_id: int) -> void:
	_opened_id = opened_id
	for port_id: int in _own_ids:
		_nodes[port_id].show_signs(port_id != opened_id)


## Cache ce que le joueur n'a pas encore découvert. `is_known` répond pour un point de la carte.
func show_known(is_known: Callable) -> void:
	for node: PortNode in _nodes.values():
		node.visible = is_known.call(MapSpace.to_map(node.position))


## Tourne ce canon du port vers sa cible et renvoie sa bouche, ou `null` : voir `PortNode.fire_gun`.
func fire_gun(port_id: int, building: int, gun: int, target: Vector2) -> Variant:
	var node: PortNode = node_for(port_id)
	return null if node == null else node.fire_gun(building, gun, target)


## La clôture de la scierie bâtie là s'efface le temps de placer une extension.
func cover_fence(port_id: int, place: Vector2, is_covered: bool) -> void:
	var node: PortNode = node_for(port_id)
	if node != null:
		node.cover_fence(node.building_places().find(place) if is_covered else -1)


func node_for(port_id: int) -> PortNode:
	return _nodes.get(port_id)

