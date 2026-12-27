class_name OrderInput
extends Node3D
## Clic droit : les navires sélectionnés attaquent l'ennemi visé, demandent quoi
## charger au port visé, fondent un port sur l'emplacement visé, débarquent
## leurs soldats à terre, ou se rendent à cet endroit. Un pirate ou un baleinier aborde
## l'ennemi ; avec Ctrl, il l'attaque pour le couler. Un baleinier traque la baleine visée et décharge son
## huile au port. Des soldats choisis avec eux prennent les clics à terre.

signal order_given(order: Order)
signal loading_requested(ship_ids: Array[int], port_id: int, screen_position: Vector2)

## Un clic à cette distance du milieu d'un navire le désigne.
const PICK_RADIUS: float = 6.0
## Vu de loin, un navire reste facile à viser : part de la hauteur visible.
const PICK_SCREEN_SHARE: float = 0.03
const PORT_PICK_RADIUS: float = 10.0
const SHIP_MIDDLE: Vector3 = Vector3(0.0, 2.5 * ModelScale.SHIP, 0.0)

var _selected_ids: Array[int] = []
var _enemy_positions: Dictionary[int, Vector2] = {}
var _whale_positions: Dictionary[int, Vector2] = {}

var _view: PlayerView
var _map: SeaMap
var _soldiers: SoldiersSelection

@onready var _marker: MeshInstance3D = $Marker


func setup(map: SeaMap, soldiers: SoldiersSelection = null) -> void:
	_map = map
	_soldiers = soldiers


func set_selected(ship_ids: Array[int]) -> void:
	_selected_ids = ship_ids


## Un point choisi hors de la mer affichée, sur la minimap, est toujours une destination.
func move_selected_to(point: Vector2) -> void:
	if not _selected_ids.is_empty():
		order_given.emit(MovementSystem.move_order(_selected_ids, point))


## Le repère montre où va le premier navire sélectionné, au centre du groupe.
func show_view(view: PlayerView) -> void:
	_view = view
	_enemy_positions.clear()
	for ship: Ship in view.ships.values():
		if ship.owner_id != view.player_id:
			_enemy_positions[ship.id] = ship.position
	_whale_positions.clear()
	for whale: Whale in view.whales.values():
		_whale_positions[whale.id] = whale.position
	_marker.visible = false
	for ship_id: int in _selected_ids:
		var ship: Ship = view.ships.get(ship_id)
		if ship != null and ship.has_destination:
			_marker.visible = true
			# Pendant une attaque, la destination change sans cesse : on montre la cible.
			_marker.position = MapSpace.to_scene(
				_enemy_positions.get(
					maxi(ship.attack_target_id, ship.boarding_target_id), ship.destination
				) as Vector2
			)
			return


func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_RIGHT:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or _selected_ids.is_empty():
		return
	var enemy_id: int = enemy_under(camera, click.position)
	if enemy_id != 0:
		_fight(enemy_id, click.ctrl_pressed)
		return
	if _soldiers != null and _soldiers.aims_at_ship(click.position):
		return
	var whale_id: int = _closest_under_pointer(camera, click.position, _whale_positions)
	if whale_id != 0:
		order_given.emit(WhalingSystem.hunt_order(_selected_ids, whale_id))
		return
	var point: Variant = MapSpace.under_pointer(camera, click.position)
	if point == null:
		return
	var oil_port_id: int = _oil_port_at(point as Vector2)
	if oil_port_id != 0:
		order_given.emit(OilUnloadingSystem.unload_order(_selected_ids, oil_port_id))
		return
	var port_id: int = _loading_port_at(point as Vector2)
	if port_id != 0:
		loading_requested.emit(_selected_ids, port_id, click.position)
		return
	var site_id: int = _founding_site_at(point as Vector2)
	if site_id != 0:
		order_given.emit(FoundingSystem.found_order(_selected_ids, site_id))
		return
	var beach: Variant = _land_under_pointer(camera, click.position)
	if beach != null:
		order_given.emit(SoldiersSystem.land_order(_selected_ids, beach as Vector2))
	elif _soldiers == null or not _soldiers.aims_at_land(click.position):
		order_given.emit(MovementSystem.move_order(_selected_ids, point as Vector2))


## Ceux qui peuvent aborder abordent, les autres attaquent. `is_sinking` : tous attaquent.
## Navire ennemi que désigne ce point de l'écran, ou 0.
func enemy_under(camera: Camera3D, pointer: Vector2) -> int:
	return _closest_under_pointer(camera, pointer, _enemy_positions)


func _fight(enemy_id: int, is_sinking: bool) -> void:
	var faction: int = _view.players[_view.player_id].faction
	var boarders: Array[int] = []
	var others: Array[int] = []
	for id: int in _selected_ids:
		var ship: Ship = _view.ships.get(id)
		if not is_sinking and ship != null and (
			BoardingSystem.can_board(_view.balance(), ship, faction)
		):
			boarders.append(id)
		else:
			others.append(id)
	if not boarders.is_empty():
		order_given.emit(BoardingSystem.board_order(boarders, enemy_id))
	if not others.is_empty():
		order_given.emit(AttackSystem.attack_order(others, enemy_id))


## Terre où débarquer les soldats de la sélection, ou null.
func _land_under_pointer(camera: Camera3D, pointer: Vector2) -> Variant:
	if not _selected_ids.any(func(id: int) -> bool: return _view.soldiers_aboard(id) != null):
		return null
	var ground: Variant = MapSpace.ground_under_pointer(camera, pointer, _map.height_at)
	return ground if ground != null and _map.height_at(ground as Vector2) > 0.0 else null


func _is_pirate() -> bool:
	return not Faction.is_merchant(_view.players[_view.player_id].faction)


## Emplacement sous le pointeur si la sélection porte un explorateur, ou 0.
func _founding_site_at(point: Vector2) -> int:
	var has_explorer: bool = _selected_ids.any(
		func(id: int) -> bool: return _view.ships.has(id) and _view.ships[id].has_explorer
	)
	if not has_explorer:
		return 0
	for site: PortSite in _view.port_sites.values():
		if site.position.distance_to(point) <= PORT_PICK_RADIUS:
			return site.id
	return 0


## Port du joueur sous le pointeur où la sélection peut charger, ou 0.
func _loading_port_at(point: Vector2) -> int:
	var is_pirate: bool = _is_pirate()
	if is_pirate and not LoadingMenu.takes_wood(_view, _selected_ids):
		return 0
	var can_load: bool = _selected_ids.any(
		func(id: int) -> bool: return _view.ships.has(id) and (
			_view.ships[id].has_room(_view.balance())
		)
	)
	if not can_load:
		return 0
	for port: Port in _view.own_ports():
		if port.position.distance_to(point) <= PORT_PICK_RADIUS and (
			not is_pirate or Goods.WOOD in port.offered_goods()
		):
			return port.id
	return 0


## Port du joueur sous le pointeur où la sélection peut laisser sa pêche, ou 0. Un autre
## navire marchand qui en porte l'emmène en Europe : il ne la rend pas au port.
func _oil_port_at(point: Vector2) -> int:
	var has_oil: bool = _selected_ids.any(func(id: int) -> bool:
		var ship: Ship = _view.ships.get(id)
		return ship != null and not OilUnloadingSystem.catch_aboard(ship).is_empty() and (
			_is_pirate() or ship.ship_class == ShipClass.WHALER
		)
	)
	if has_oil:
		for port: Port in _view.own_ports():
			if port.position.distance_to(point) <= PORT_PICK_RADIUS:
				return port.id
	return 0


## Navire ou baleine le plus proche du pointeur parmi `places`, ou 0.
func _closest_under_pointer(
	camera: Camera3D, screen_position: Vector2, places: Dictionary[int, Vector2]
) -> int:
	var origin: Vector3 = camera.project_ray_origin(screen_position)
	var direction: Vector3 = camera.project_ray_normal(screen_position)
	var picked: int = 0
	var picked_distance: float = maxf(PICK_RADIUS, camera.size * PICK_SCREEN_SHARE)
	for id: int in places:
		var middle: Vector3 = MapSpace.to_scene(places[id]) + SHIP_MIDDLE
		var distance: float = (middle - origin).cross(direction).length()
		if distance <= picked_distance:
			picked = id
			picked_distance = distance
	return picked
