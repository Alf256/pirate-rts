class_name PortDisplay
extends Node3D
## Affiche les ports de la vue reçue.

## Un bâtiment occupe maintenant cette place.
signal ground_taken(center: Vector2, radius: float)
## Le sol doit être aplani à ces places, les seules bâties par ce port.
signal town_changed(port_id: int, places: PackedVector2Array)

const PORT_SCENE: PackedScene = preload("res://game/ports/port_node.tscn")

var _map: SeaMap = SeaMap.open_sea()
var _ground: Callable
var _nodes: Dictionary[int, PortNode] = {}
var _own_ids: Array[int] = []
## Places bâties ou en chantier de chaque port.
var _towns: Dictionary[int, PackedVector2Array] = {}
## Camp montré pour chaque port.
var _owners: Dictionary[int, int] = {}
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
		_show_buildings(port, view.settlers_of(port.id), balance)
		_nodes[port.id].show_light_out(port.is_light_out)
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


func _show_buildings(port: Port, settlers: Array[Settlers], balance: Balance) -> void:
	var node: PortNode = _nodes[port.id]
	_level_town(port, settlers, balance.harvest_range)
	for index: int in range(node.building_count(), port.buildings.size()):
		var building: int = port.buildings[index]
		var place: Vector2 = port.building_places[index]
		node.add_building(building, place, building_yaw(
			_map, building, place, port.building_turns[index]
		))
		ground_taken.emit(place, balance.building_radius)
	for index: int in port.buildings.size():
		node.show_building_level(index, port.building_levels[index])
		node.show_stopped(index, port.is_stopped(index))
		node.show_solidity(
			index, 1.0 - port.damage_of(index) / balance.building_solidity(
				port.owner_id, port.building_levels[index]
			)
		)
	for unit: Settlers in settlers:
		if unit.building != Building.NONE and not node.has_worksite(unit.id):
			node.add_worksite(unit.id, unit.building, unit.building_place, building_yaw(
				_map, unit.building, unit.building_place, unit.building_turn
			))
			ground_taken.emit(unit.building_place, balance.building_radius)
		elif unit.building == Building.NONE:
			node.remove_worksite(unit.id)
		if node.has_worksite(unit.id):
			node.show_worksite(
				unit.id, 1.0 - unit.building_time_left / balance.work_time_of(
					unit.owner_id, balance.building_time
				)
			)


## À faire avant de poser les modèles sur le sol.
func _level_town(port: Port, settlers: Array[Settlers], harvest_range: float) -> void:
	var places: PackedVector2Array = port.building_places.duplicate()
	for goods: int in port.opened:
		places.append(_map.farmhouse_place(
			_map.deposit_for(port.position, harvest_range, goods)
		))
	for unit: Settlers in settlers:
		if unit.building != Building.NONE and unit.building_place not in places:
			places.append(unit.building_place)
	if _towns.get(port.id, PackedVector2Array()) != places:
		_towns[port.id] = places
		town_changed.emit(port.id, places)


func _show_construction(node: PortNode, port: Port, is_awaited: bool) -> void:
	var is_new: bool = node.slip() == null
	node.show_construction(_map, port, is_awaited)
	if is_new and node.slip() != null:
		ground_taken.emit(MapSpace.to_map(node.slip().global_position), Slipway.HALF_LENGTH)


## Orientation d'un bâtiment : sa façade et ses gens font face au joueur, sauf un chantier
## naval, tourné vers l'eau la plus proche. Puis les crans du joueur.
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


func node_for(port_id: int) -> PortNode:
	return _nodes.get(port_id)

