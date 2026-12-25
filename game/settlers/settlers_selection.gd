class_name SettlersSelection
extends Node3D
## Unité de colons choisie, entourée au sol, comme les arbres qu'elle abat. Un clic
## gauche sur une unité la choisit, un clic droit sur un gisement ou un arbre l'y
## envoie.

signal picked(settlers_id: int)
signal order_given(order: Order)
signal sent(message: String)

const RING_SCENE: PackedScene = preload("res://game/selection/selection_ring.tscn")
## Le cercle suit le zoom, mais entoure toujours l'unité.
const RING_SCALE: float = 0.4
const MIN_RING_SCALE: float = 0.17
## Distance à l'écran, et sur la carte vue de près, où un clic désigne une unité.
const CLICK_RADIUS: float = 24.0
const PICK_RADIUS: float = 2.0
## Distance à laquelle un clic désigne un gisement, puis part de la hauteur visible.
const DEPOSIT_RADIUS: float = 9.0
const DEPOSIT_SCREEN_SHARE: float = 0.03
## De même pour un arbre, visé au milieu de son feuillage.
const TREE_RADIUS: float = 2.5
const TREE_SCREEN_SHARE: float = 0.02
const TREE_MIDDLE: float = 1.9
const TREE_RING_RADIUS: float = 1.4
const TREE_COLOR: Color = Color(1.0, 0.86, 0.45, 0.9)
const AIM_COLOR: Color = Color(1.0, 1.0, 1.0, 0.9)

var _view: PlayerView
var _map: SeaMap
## Arbres abattus, tenus à jour par la carte affichée.
var _felled: Dictionary[int, bool]
var _settlers: SettlersDisplay
var _deposits: DepositDisplay
var _chosen_id: int = 0
var _ring: Node3D = RING_SCENE.instantiate()
## Un cercle par arbre à abattre, et un pour celui que vise le pointeur.
var _tree_rings: Array[RangeRing] = []
var _aim_ring: RangeRing


func setup(
	map: SeaMap, felled: Dictionary[int, bool], settlers: SettlersDisplay,
	deposits: DepositDisplay
) -> void:
	_map = map
	_felled = felled
	_settlers = settlers
	_deposits = deposits


func _ready() -> void:
	add_child(_ring)
	_ring.top_level = true
	for _index: int in Balance.new().trees_per_load:
		_tree_rings.append(_create_tree_ring(TREE_COLOR))
	_aim_ring = _create_tree_ring(AIM_COLOR)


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
	_ring.visible = node != null and node.is_outside()
	if _ring.visible:
		_ring.global_position = node.global_position
		var zoom: float = get_viewport().get_camera_3d().size / SignScale.REFERENCE
		_ring.scale = Vector3.ONE * clampf(
			RING_SCALE * zoom, MIN_RING_SCALE, RING_SCALE * SignScale.MAX_FACTOR
		)
	_show_trees()


func _unhandled_input(event: InputEvent) -> void:
	var unit: Settlers = _chosen()
	var motion := event as InputEventMouseMotion
	if motion != null:
		_show_on(_aim_ring, Forest.NO_TREE if unit == null else _tree_under(motion.position))
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_RIGHT:
		return
	if unit == null:
		return
	var deposit: Deposit = _deposit_under(click.position)
	var tree: int = _tree_under(click.position)
	var sentence: String = "Tes colons vont %s"
	if unit.is_travelling() and not unit.is_outbound:
		sentence = "Après ce trajet, tes colons iront %s"
	# L'hôte refuse ce qui est hors de portée, et dit pourquoi.
	if deposit != null:
		sent.emit(sentence % _errand(unit, deposit.goods))
		order_given.emit(HarvestSystem.assign_order(_chosen_id, deposit.goods))
	elif tree != Forest.NO_TREE:
		sent.emit(sentence % "abattre ces arbres")
		order_given.emit(
			WoodcuttingSystem.cut_order(_chosen_id, _map.forest().position_of(tree))
		)


## Ce que ces colons vont faire au gisement.
func _errand(unit: Settlers, goods: int) -> String:
	if OpeningSystem.is_needed(
		_view.ports[unit.port_id], _view.settlers_of(unit.port_id), goods
	):
		return "bâtir : %s" % Deposit.EXPLOITATIONS[goods].to_lower()
	return "chercher : %s" % GoodsNames.NAMES[goods].to_lower()


func _chosen() -> Settlers:
	return null if _view == null else _view.settlers.get(_chosen_id)


## Entoure les arbres que l'unité choisie abat pendant ce trajet.
func _show_trees() -> void:
	var unit: Settlers = _chosen()
	for index: int in _tree_rings.size():
		var is_aimed: bool = unit != null and index < unit.trees.size()
		_show_on(_tree_rings[index], unit.trees[index] if is_aimed else Forest.NO_TREE)
	if unit == null:
		_aim_ring.hide()


func _show_on(ring: RangeRing, tree: int) -> void:
	ring.visible = tree != Forest.NO_TREE and not _felled.has(tree)
	if ring.visible:
		ring.position = _map.forest().place_of(tree).origin + Vector3.UP * 0.15


func _create_tree_ring(color: Color) -> RangeRing:
	var ring := RangeRing.new()
	ring.show_range(TREE_RING_RADIUS, color, 0.12)
	ring.hide()
	add_child(ring)
	return ring


## Arbre debout le plus proche du pointeur, ou `Forest.NO_TREE`.
func _tree_under(pointer: Vector2) -> int:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var ground: Variant = MapSpace.ground_under_pointer(camera, pointer, _map.height_at)
	if ground == null:
		return Forest.NO_TREE
	var origin: Vector3 = camera.project_ray_origin(pointer)
	var direction: Vector3 = camera.project_ray_normal(pointer)
	var closest: float = maxf(TREE_RADIUS, camera.size * TREE_SCREEN_SHARE)
	var found: int = Forest.NO_TREE
	for tree: int in _map.forest().near(ground as Vector2, closest * 3.0):
		if _felled.has(tree):
			continue
		var middle: Vector3 = _map.forest().place_of(tree).origin + Vector3.UP * TREE_MIDDLE
		var distance: float = (middle - origin).cross(direction).length()
		if distance < closest:
			closest = distance
			found = tree
	return found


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
