class_name SettlersSelection
extends Node3D
## Unité de colons choisie, entourée au sol. Un clic gauche sur une unité la
## choisit, un clic droit sur un gisement l'envoie y récolter.

signal picked(settlers_id: int)
signal order_given(order: Order)
signal sent(message: String)

const RING_SCENE: PackedScene = preload("res://game/selection/selection_ring.tscn")
## Le cercle suit le zoom, mais entoure toujours l'unité.
const RING_SCALE: float = 0.4
const MIN_RING_SCALE: float = 0.17
## Distance à l'écran, et sur la carte vue de près, où un clic désigne une unité.
const CLICK_RADIUS: float = 24.0
const PICK_RADIUS: float = 1.2
## Distance à laquelle un clic désigne un gisement, puis part de la hauteur visible.
const DEPOSIT_RADIUS: float = 6.0
const DEPOSIT_SCREEN_SHARE: float = 0.03

var _view: PlayerView
var _map: SeaMap
var _settlers: SettlersDisplay
var _deposits: DepositDisplay
var _chosen_id: int = 0
var _ring: Node3D = RING_SCENE.instantiate()


func setup(map: SeaMap, settlers: SettlersDisplay, deposits: DepositDisplay) -> void:
	_map = map
	_settlers = settlers
	_deposits = deposits


func _ready() -> void:
	add_child(_ring)
	hide()


func show_view(view: PlayerView) -> void:
	_view = view


## 0 : aucune.
func show_chosen(settlers_id: int) -> void:
	_chosen_id = settlers_id


## Clic gauche qui ne vise aucun navire.
func pick(pointer: Vector2) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var pixels_per_unit: float = get_viewport().get_visible_rect().size.y / camera.size
	var closest: float = maxf(CLICK_RADIUS, PICK_RADIUS * pixels_per_unit)
	var found: int = 0
	for unit: Settlers in _view.settlers.values():
		var node: SettlersNode = _settlers.node_for(unit.id)
		if unit.owner_id != _view.player_id or not node.is_outside():
			continue
		var distance: float = camera.unproject_position(node.global_position).distance_to(pointer)
		if distance < closest:
			closest = distance
			found = unit.id
	if found != 0:
		picked.emit(found)


func _process(_delta: float) -> void:
	var node: SettlersNode = _settlers.node_for(_chosen_id) if _settlers != null else null
	visible = node != null and node.is_outside()
	if visible:
		global_position = node.global_position
		var zoom: float = get_viewport().get_camera_3d().size / SignScale.REFERENCE
		_ring.scale = Vector3.ONE * clampf(RING_SCALE * zoom, MIN_RING_SCALE, RING_SCALE * SignScale.MAX_FACTOR)


func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_RIGHT:
		return
	if _view == null or not _view.settlers.has(_chosen_id):
		return
	var deposit: Deposit = _deposit_under(click.position)
	if deposit == null:
		return
	var goods: String = GoodsNames.NAMES[deposit.goods].to_lower()
	if _view.settlers[_chosen_id].is_travelling():
		sent.emit("Après ce trajet, tes colons iront chercher : %s" % goods)
	else:
		sent.emit("Tes colons vont chercher : %s" % goods)
	# L'hôte refuse une ressource hors de portée, et dit pourquoi.
	order_given.emit(HarvestSystem.assign_order(_chosen_id, deposit.goods))


func _deposit_under(pointer: Vector2) -> Deposit:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var origin: Vector3 = camera.project_ray_origin(pointer)
	var direction: Vector3 = camera.project_ray_normal(pointer)
	var closest: float = maxf(DEPOSIT_RADIUS, camera.size * DEPOSIT_SCREEN_SHARE)
	var found: Deposit = null
	for deposit: Deposit in _map.deposits:
		var place: Vector3 = _deposits.node_for(deposit).global_position
		var distance: float = (place - origin).cross(direction).length()
		if distance < closest:
			closest = distance
			found = deposit
	return found
