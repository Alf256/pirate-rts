class_name OrderInput
extends Node3D
## Clic droit : les navires sélectionnés attaquent l'ennemi visé, vont échanger
## au port visé, fondent un port sur l'emplacement visé, débarquent
## leurs soldats à terre, ou se rendent à cet endroit. Un pirate ou un baleinier aborde
## l'ennemi ; avec Ctrl, il l'attaque pour le couler. Un baleinier traque la baleine visée, les
## autres navires la canonnent. Une barque de pêche suit le banc de poissons visé. Avec Ctrl, un clic à terre la fait pilonner. Des soldats choisis avec eux prennent les clics à terre.

signal order_given(order: Order)
## Conseil à montrer au joueur avant qu'un navire n'arrive.
signal advised(text: String)
signal exchange_requested(ship_ids: Array[int], port_id: int)

## Un clic à cette distance du milieu d'un navire le désigne.
const PICK_RADIUS: float = 6.0
## Vu de loin, un navire reste facile à viser : part de la hauteur visible.
const PICK_SCREEN_SHARE: float = 0.03
const PORT_PICK_RADIUS: float = 10.0
## Un banc s'étale : un clic au milieu des poissons suffit.
const SHOAL_PICK_RADIUS: float = 16.0
const EMPTY_FOUNDING: String = (
	"Cale vide : la nouvelle colonie n'aura rien. Pour l'aider, chargez du bois dans un port avant de la fonder"
)
const EXCHANGE_CURSOR: Texture2D = preload("res://assets/hud/exchange.svg")
const SHIP_MIDDLE: Vector3 = Vector3(0.0, 2.5 * ModelScale.SHIP, 0.0)

var _selected_ids: Array[int] = []
var _enemy_positions: Dictionary[int, Vector2] = {}
var _whale_positions: Dictionary[int, Vector2] = {}

var _view: PlayerView
var _map: SeaMap
var _soldiers: SoldiersSelection
## Vrai quand le curseur montre les flèches de l'échange.
var is_exchange_shown: bool = false

@onready var _marker: MeshInstance3D = $Marker


func setup(map: SeaMap, soldiers: SoldiersSelection = null) -> void:
	_map = map
	_soldiers = soldiers


func _process(_delta: float) -> void:
	_show_exchange_cursor(_is_over_exchange_port())


func _exit_tree() -> void:
	_show_exchange_cursor(false)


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
		if ship != null and ship.is_bombarding:
			_marker.visible = true
			_marker.position = MapSpace.to_scene(ship.bombard_place) + Vector3.UP * _map.height_at(ship.bombard_place)
			return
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
	if click.ctrl_pressed:
		var shelled: Variant = MapSpace.ground_under_pointer(camera, click.position, _map.height_at)
		if shelled != null and _map.height_at(shelled as Vector2) > 0.0:
			order_given.emit(BombardSystem.bombard_order(_selected_ids, shelled as Vector2))
			return
	if _soldiers != null and _soldiers.aims_at_ship(click.position):
		return
	var whale_id: int = whale_under(camera, click.position)
	if whale_id != 0:
		_strike_whale(whale_id)
		return
	var point: Variant = MapSpace.under_pointer(camera, click.position)
	if point == null:
		return
	var boats: Array[int] = _selected_ids.filter(func(id: int) -> bool:
		return _view.ships.has(id) and _view.ships[id].is_fishing_boat()
	)
	var shoal_id: int = 0 if boats.is_empty() else _shoal_at(point as Vector2)
	if shoal_id != 0:
		order_given.emit(FishingSystem.fish_order(boats, shoal_id))
		return
	var port_id: int = _exchange_port_at(point as Vector2)
	if port_id != 0:
		order_given.emit(ExchangeSystem.dock_order(_selected_ids, port_id))
		exchange_requested.emit(_selected_ids, port_id)
		return
	var site_id: int = _founding_site_at(point as Vector2)
	if site_id != 0:
		# Le conseil d'abord : un refus de l'ordre le remplace à l'écran.
		var founder: Ship = FoundingSystem.nearest_with_explorer(
			_view.ships, _selected_ids, _view.port_sites[site_id]
		)
		if founder.hold.is_empty():
			advised.emit(EMPTY_FOUNDING)
		order_given.emit(FoundingSystem.found_order(_selected_ids, site_id))
		return
	var beach: Variant = _land_under_pointer(camera, click.position)
	if beach != null:
		order_given.emit(SoldiersSystem.land_order(_selected_ids, beach as Vector2))
	elif _soldiers == null or not _soldiers.aims_at_land(click.position):
		order_given.emit(MovementSystem.move_order(_selected_ids, point as Vector2))


## Banc de poissons à ce point, même au fond, ou 0.
func _shoal_at(point: Vector2) -> int:
	for shoal: FishShoal in _view.shoals.values():
		if shoal.position.distance_to(point) <= SHOAL_PICK_RADIUS:
			return shoal.id
	return 0


func _show_exchange_cursor(is_shown: bool) -> void:
	if is_shown == is_exchange_shown:
		return
	is_exchange_shown = is_shown
	Input.set_custom_mouse_cursor(
		EXCHANGE_CURSOR if is_shown else null, Input.CURSOR_ARROW,
		EXCHANGE_CURSOR.get_size() / 2.0 if is_shown else Vector2.ZERO
	)


## Rien au-dessus de l'interface, qui prend les clics.
func _is_over_exchange_port() -> bool:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or _view == null or _selected_ids.is_empty() or (
		get_viewport().gui_get_hovered_control() != null
	):
		return false
	var point: Variant = MapSpace.under_pointer(camera, get_viewport().get_mouse_position())
	return point != null and _exchange_port_at(point as Vector2) != 0


## Ceux qui peuvent aborder abordent, les autres attaquent. `is_sinking` : tous attaquent.
## Navire ennemi que désigne ce point de l'écran, ou 0.
func enemy_under(camera: Camera3D, pointer: Vector2) -> int:
	return _closest_under_pointer(camera, pointer, _enemy_positions)


## Baleine que désigne ce point de l'écran, ou 0.
func whale_under(camera: Camera3D, pointer: Vector2) -> int:
	return _closest_under_pointer(camera, pointer, _whale_positions)


func _strike_whale(whale_id: int) -> void:
	var whalers: Array[int] = []
	var others: Array[int] = []
	for id: int in _selected_ids:
		var ship: Ship = _view.ships.get(id)
		if ship != null and ship.ship_class == ShipClass.WHALER:
			whalers.append(id)
		else:
			others.append(id)
	if not whalers.is_empty():
		order_given.emit(WhalingSystem.hunt_order(whalers, whale_id))
	if not others.is_empty():
		order_given.emit(AttackSystem.attack_order(others, whale_id))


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


## Port du joueur à ce point, si la sélection a une cale pour y échanger, ou 0.
func _exchange_port_at(point: Vector2) -> int:
	var has_a_hold: bool = _selected_ids.any(func(id: int) -> bool:
		return _view.ships.has(id) and _view.balance().holds_of(_view.ships[id]) > 0
	)
	if has_a_hold:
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
