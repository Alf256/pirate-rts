class_name SettlersSelection
extends Node3D
## Unités de colons choisies, entourées au sol, comme les arbres qu'elles abattent. Un
## clic gauche ou un rectangle les choisit, un clic droit sur un gisement ou un arbre
## les y envoie.

## Première des unités choisies : la barre montre son port.
signal picked(settlers_id: int)
## Toutes les unités choisies, après `picked`.
signal grouped(settlers_ids: Array[int])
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
var _chosen_ids: Array[int] = []
## Un cercle par unité choisie ; il en reste de côté quand le groupe diminue.
var _rings: Array[Node3D] = []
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
	_add_ring()
	_aim_ring = _create_tree_ring(AIM_COLOR)


func show_view(view: PlayerView) -> void:
	_view = view


## Une seule unité, ou aucune : 0.
func show_chosen(settlers_id: int) -> void:
	_chosen_ids.clear()
	if settlers_id != 0:
		_chosen_ids.append(settlers_id)


func chosen_ids() -> Array[int]:
	return _chosen_ids.duplicate()


## Clic gauche qui ne vise ni navire ni soldats.
func pick(pointer: Vector2, is_adding: bool = false) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var pixels_per_unit: float = get_viewport().get_visible_rect().size.y / camera.size
	var closest: float = maxf(CLICK_RADIUS, PICK_RADIUS * pixels_per_unit)
	var found: Array[int] = []
	for settlers_id: int in _own_outside():
		var place: Vector3 = _settlers.node_for(settlers_id).global_position
		var distance: float = camera.unproject_position(place).distance_to(pointer)
		if distance < closest:
			closest = distance
			found = [settlers_id]
	_choose(found, is_adding)


## Rectangle tracé à l'écran, sans navire ni soldats.
func frame(rectangle: Rect2, is_adding: bool) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	_choose(_own_outside().filter(func(id: int) -> bool:
		return rectangle.has_point(
			camera.unproject_position(_settlers.node_for(id).global_position)
		)
	), is_adding)


func _choose(found: Array[int], is_adding: bool) -> void:
	if found.is_empty():
		return
	var group: Array[int] = chosen_ids() if is_adding else ([] as Array[int])
	for settlers_id: int in found:
		if settlers_id not in group:
			group.append(settlers_id)
	# La barre répond en ne choisissant que la première.
	picked.emit(group[0])
	_chosen_ids = group
	grouped.emit(chosen_ids())


func _own_outside() -> Array[int]:
	var ids: Array[int] = []
	for unit: Settlers in _view.settlers.values():
		if unit.owner_id == _view.player_id and _settlers.node_for(unit.id).is_outside():
			ids.append(unit.id)
	return ids


func _process(_delta: float) -> void:
	while _rings.size() < _chosen_ids.size():
		_add_ring()
	for index: int in _rings.size():
		var node: SettlersNode = null
		if index < _chosen_ids.size() and _settlers != null:
			node = _settlers.node_for(_chosen_ids[index])
		var ring: Node3D = _rings[index]
		ring.visible = node != null and node.is_outside()
		if ring.visible:
			ring.global_position = node.global_position
			var zoom: float = get_viewport().get_camera_3d().size / SignScale.REFERENCE
			ring.scale = Vector3.ONE * clampf(
				RING_SCALE * zoom, MIN_RING_SCALE, RING_SCALE * SignScale.MAX_FACTOR
			)
	_show_trees()


func _unhandled_input(event: InputEvent) -> void:
	var units: Array[Settlers] = _chosen()
	var motion := event as InputEventMouseMotion
	if motion != null:
		_show_on(_aim_ring, Forest.NO_TREE if units.is_empty() else _tree_under(motion.position))
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_RIGHT:
		return
	if units.is_empty():
		return
	var deposit: Deposit = _deposit_under(click.position)
	var tree: int = _tree_under(click.position) if deposit == null else Forest.NO_TREE
	if deposit != null:
		# L'ordre ne nomme qu'une ressource : un autre port en a peut-être un gisement à lui.
		units = _able_or_all(units, func(port: Port) -> bool:
			return deposit.goods in port.harvestable and (
				deposit in _map.deposits_within(port.position, _view.balance().harvest_range)
			)
		)
	elif tree != Forest.NO_TREE:
		units = _able_or_all(units, func(port: Port) -> bool:
			return tree in _map.forest().reachable(port.position, _view.balance().harvest_range)
		)
	var unit: Settlers = units[0]
	var sentence: String = "Tes colons vont %s"
	if unit.is_travelling() and not unit.is_outbound:
		sentence = "Après ce trajet, tes colons iront %s"
	# L'hôte refuse ce qui est hors de portée, et dit pourquoi.
	if deposit != null:
		sent.emit(sentence % _errand(unit, deposit.goods))
		for sent_unit: Settlers in units:
			order_given.emit(HarvestSystem.assign_order(sent_unit.id, deposit.goods))
	elif tree != Forest.NO_TREE:
		sent.emit(sentence % "abattre ces arbres")
		for sent_unit: Settlers in units:
			order_given.emit(
				WoodcuttingSystem.cut_order(sent_unit.id, _map.forest().position_of(tree))
			)


## Unités dont le port permet ce travail. S'il n'y en a aucune, toutes, pour que l'hôte
## dise pourquoi il refuse.
func _able_or_all(units: Array[Settlers], is_able: Callable) -> Array[Settlers]:
	var able: Array[Settlers] = units.filter(
		func(unit: Settlers) -> bool: return is_able.call(_view.ports[unit.port_id])
	)
	return units if able.is_empty() else able


## Ce que ces colons vont faire au gisement.
func _errand(unit: Settlers, goods: int) -> String:
	if OpeningSystem.is_needed(
		_view.ports[unit.port_id], _view.settlers_of(unit.port_id), goods
	):
		return "bâtir : %s" % Deposit.EXPLOITATIONS[goods].to_lower()
	return "chercher : %s" % GoodsNames.NAMES[goods].to_lower()


func _chosen() -> Array[Settlers]:
	var units: Array[Settlers] = []
	for settlers_id: int in _chosen_ids:
		if _view != null and _view.settlers.has(settlers_id):
			units.append(_view.settlers[settlers_id])
	return units


func _add_ring() -> void:
	var ring: Node3D = RING_SCENE.instantiate()
	add_child(ring)
	ring.top_level = true
	ring.hide()
	_rings.append(ring)


## Entoure les arbres que les unités choisies abattent pendant ce trajet.
func _show_trees() -> void:
	var trees: PackedInt32Array = []
	for unit: Settlers in _chosen():
		trees.append_array(unit.trees)
	while _tree_rings.size() < trees.size():
		_tree_rings.append(_create_tree_ring(TREE_COLOR))
	for index: int in _tree_rings.size():
		_show_on(_tree_rings[index], trees[index] if index < trees.size() else Forest.NO_TREE)
	if _chosen_ids.is_empty():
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
