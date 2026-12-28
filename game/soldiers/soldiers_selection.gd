class_name SoldiersSelection
extends Node3D
## Unités de soldats choisies, entourées au sol. Un clic gauche ou un rectangle les
## choisit ; un clic droit les envoie à cet endroit, leur fait attaquer l'ennemi visé, ou
## les fait embarquer sur ce navire. Un dresseur envoie un ouistiti voler le port ennemi visé. Au
## double-clic, ils y courent. T : ils creusent une tranchée face au pointeur.

## Touche physique : la même lettre sur un clavier QWERTY ou AZERTY.
const TRENCH_KEY: Key = KEY_T

signal chosen(soldiers_ids: Array[int])
signal order_given(order: Order)

const RING_SCENE: PackedScene = preload("res://game/selection/selection_ring.tscn")
## Le cercle suit le zoom, mais entoure toujours l'unité.
const RING_SCALE: float = 0.45
const MIN_RING_SCALE: float = 0.25
## Distance à l'écran, et sur la carte vue de près, où un clic désigne une unité.
const CLICK_RADIUS: float = 26.0
const PICK_RADIUS: float = 1.8
const TARGET_RADIUS: float = 1.5
const TARGET_COLOR: Color = Color(0.55, 1.0, 0.55, 0.9)
const ENEMY_COLOR: Color = Color(1.0, 0.32, 0.24, 0.95)
## Écart entre deux unités envoyées au même endroit.
const SPACING: float = 5.0

## Des navires sont choisis avec eux : un clic en mer ne s'adresse alors pas aux soldats.
var is_with_ships: bool = false

var _view: PlayerView
var _map: SeaMap
var _soldiers: SoldiersDisplay
var _fleet: FleetDisplay
var _roads: RoadDisplay
var _ports: PortDisplay
## Un cercle par unité choisie, et un là où elle va.
var _rings: Dictionary[int, Node3D] = {}
var _targets: Dictionary[int, RangeRing] = {}


func setup(
	map: SeaMap, soldiers: SoldiersDisplay, fleet: FleetDisplay, roads: RoadDisplay,
	ports: PortDisplay
) -> void:
	_ports = ports
	_roads = roads
	_map = map
	_soldiers = soldiers
	_fleet = fleet


## Une unité perdue ou embarquée n'est plus choisie.
func show_view(view: PlayerView) -> void:
	_view = view
	choose(chosen_ids().filter(func(id: int) -> bool:
		return view.soldiers.has(id) and not view.soldiers[id].is_aboard()
	))
	for soldiers_id: int in _targets:
		var unit: Soldiers = view.soldiers[soldiers_id]
		var target: RangeRing = _targets[soldiers_id]
		var is_attacking: bool = unit.target_id != 0
		target.visible = unit.has_destination or is_attacking
		if target.visible:
			var place: Vector2 = unit.target_position if is_attacking else unit.destination
			target.show_range(TARGET_RADIUS, ENEMY_COLOR if is_attacking else TARGET_COLOR, 0.25)
			target.position = MapSpace.to_scene(place) + Vector3.UP * (
				maxf(_map.height_at(place), 0.0) + 0.2
			)


func chosen_ids() -> Array[int]:
	return _rings.keys()


func choose(soldiers_ids: Array[int]) -> void:
	if soldiers_ids == chosen_ids():
		return
	for soldiers_id: int in chosen_ids():
		if soldiers_id not in soldiers_ids:
			_rings[soldiers_id].queue_free()
			_rings.erase(soldiers_id)
			_targets[soldiers_id].queue_free()
			_targets.erase(soldiers_id)
	for soldiers_id: int in soldiers_ids:
		if not _rings.has(soldiers_id):
			var ring: Node3D = RING_SCENE.instantiate()
			ring.hide()
			add_child(ring)
			_rings[soldiers_id] = ring
			var target := RangeRing.new()
			target.show_range(TARGET_RADIUS, TARGET_COLOR, 0.25)
			target.hide()
			add_child(target)
			_targets[soldiers_id] = target
	chosen.emit(chosen_ids())


## Clic gauche qui ne vise aucun navire. Vrai s'il désigne une unité du joueur.
func pick(pointer: Vector2, is_adding: bool = false) -> bool:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var pixels_per_unit: float = get_viewport().get_visible_rect().size.y / camera.size
	var closest: float = maxf(CLICK_RADIUS, PICK_RADIUS * pixels_per_unit)
	var found: Array[int] = []
	for soldiers_id: int in _own_ashore():
		var place: Vector3 = _soldiers.node_for(soldiers_id).global_position
		var distance: float = camera.unproject_position(place).distance_to(pointer)
		if distance < closest:
			closest = distance
			found = [soldiers_id]
	_choose_found(found, is_adding)
	return not found.is_empty()


## Rectangle tracé à l'écran.
func frame(rectangle: Rect2, is_adding: bool) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	_choose_found(_own_ashore().filter(func(id: int) -> bool:
		return rectangle.has_point(
			camera.unproject_position(_soldiers.node_for(id).global_position)
		)
	), is_adding)


## Vrai si un clic droit ici fait embarquer les soldats choisis.
func aims_at_ship(pointer: Vector2) -> bool:
	return not _rings.is_empty() and _own_ship_under(get_viewport().get_camera_3d(), pointer) != 0


## Vrai si un clic droit ici fait marcher les soldats choisis.
func aims_at_land(pointer: Vector2) -> bool:
	if _rings.is_empty():
		return false
	var point: Variant = MapSpace.ground_under_pointer(
		get_viewport().get_camera_3d(), pointer, _map.height_at
	)
	return point != null and _map.height_at(point as Vector2) > 0.0


func _choose_found(found: Array[int], is_adding: bool) -> void:
	var group: Array[int] = chosen_ids() if is_adding else ([] as Array[int])
	for soldiers_id: int in found:
		if soldiers_id not in group:
			group.append(soldiers_id)
	choose(group)


func _own_ashore() -> Array[int]:
	var ids: Array[int] = []
	for unit: Soldiers in _view.soldiers.values():
		if unit.owner_id == _view.player_id and _soldiers.node_for(unit.id) != null:
			ids.append(unit.id)
	return ids


func _process(_delta: float) -> void:
	for soldiers_id: int in _rings:
		var node: SoldiersNode = _soldiers.node_for(soldiers_id)
		var ring: Node3D = _rings[soldiers_id]
		ring.visible = node != null
		if node == null:
			continue
		ring.global_position = node.global_position
		var zoom: float = get_viewport().get_camera_3d().size / SignScale.REFERENCE
		ring.scale = Vector3.ONE * clampf(
			RING_SCALE * zoom, MIN_RING_SCALE, RING_SCALE * SignScale.MAX_FACTOR
		)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if (
		key == null or not key.pressed or key.echo or key.physical_keycode != TRENCH_KEY
		or key.ctrl_pressed or key.alt_pressed or key.meta_pressed
	):
		return
	var point: Variant = MapSpace.ground_under_pointer(
		get_viewport().get_camera_3d(), get_viewport().get_mouse_position(), _map.height_at
	)
	for soldiers_id: int in _rings:
		order_given.emit(TrenchSystem.dig_order(soldiers_id, point if point != null else Vector2.ZERO))


func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_RIGHT:
		return
	if _rings.is_empty() or (is_with_ships and click.ctrl_pressed):
		return
	if click.double_click:
		# Le premier clic a déjà dit où.
		for soldiers_id: int in _rings:
			order_given.emit(SoldiersSystem.run_order(soldiers_id))
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	var fighters: Array[int] = chosen_ids()
	var target: Port = _enemy_port_under(camera, click.position)
	if target != null:
		for soldiers_id: int in chosen_ids():
			if _view.soldiers[soldiers_id].weapon == SoldiersWeapon.MARMOSETS:
				fighters.erase(soldiers_id)
				order_given.emit(MarmosetSystem.steal_order(soldiers_id, target.position))
		if fighters.is_empty():
			return
	var enemy: Variant = _enemy_under(camera, click.position)
	if enemy != null:
		for soldiers_id: int in fighters:
			order_given.emit(LandCombatSystem.attack_order(soldiers_id, enemy as Vector2))
		return
	var ship_id: int = _own_ship_under(camera, click.position)
	if ship_id != 0:
		# Un navire porte une seule unité : la plus proche passe, l'hôte refuse les autres.
		for soldiers_id: int in _sorted_by(func(unit: Soldiers) -> float:
			return unit.position.distance_to(_view.ships[ship_id].position)
		):
			order_given.emit(SoldiersSystem.embark_order(soldiers_id, ship_id))
		return
	if is_with_ships and not aims_at_land(click.position):
		return
	# L'hôte refuse la mer et les autres îles, et dit pourquoi.
	var point: Variant = MapSpace.ground_under_pointer(camera, click.position, _map.height_at)
	if point != null:
		_send_side_by_side(fighters, point as Vector2)


## En ligne face à leur marche, chacune de son côté pour ne pas se croiser.
func _send_side_by_side(ids: Array[int], point: Vector2) -> void:
	var middle := Vector2.ZERO
	for soldiers_id: int in ids:
		middle += _view.soldiers[soldiers_id].position / ids.size()
	var side: Vector2 = middle.direction_to(point).orthogonal()
	var ordered: Array[int] = _sorted_by(
		func(unit: Soldiers) -> float: return unit.position.dot(side)
	).filter(func(id: int) -> bool: return id in ids)
	for index: int in ordered.size():
		var place: Vector2 = point + side * SPACING * (index - (ordered.size() - 1) / 2.0)
		# Au bord de l'eau, mieux vaut se serrer que d'être refusé.
		if _map.height_at(place) <= 0.0:
			place = point
		order_given.emit(SoldiersSystem.move_order(ordered[index], place))


## Unités choisies, de la plus petite valeur à la plus grande.
func _sorted_by(value: Callable) -> Array[int]:
	var ids: Array[int] = chosen_ids()
	ids.sort_custom(func(a: int, b: int) -> bool:
		return value.call(_view.soldiers[a]) < value.call(_view.soldiers[b])
	)
	return ids


## Place sur la carte de l'ennemi sous le pointeur, ou null. Un navire se laisse aux
## navires choisis avec les soldats.
func _enemy_under(camera: Camera3D, pointer: Vector2) -> Variant:
	var places: Dictionary[Node3D, Vector2] = {}
	for unit: Soldiers in _view.soldiers.values():
		if unit.owner_id != _view.player_id and _soldiers.node_for(unit.id) != null:
			places[_soldiers.node_for(unit.id)] = unit.position
	for cart: Cart in _view.carts():
		if cart.owner_id != _view.player_id and cart.is_outside() and not cart.is_fleeing():
			for body: Node3D in _roads.cart_node(cart.id).bodies():
				places[body] = cart.position
	for ship: Ship in _view.ships.values():
		if ship.owner_id != _view.player_id and not is_with_ships:
			places[_fleet.node_for(ship.id)] = ship.position
	for port: Port in _view.ports.values():
		if port.owner_id != _view.player_id:
			for index: int in port.buildings.size():
				places[_ports.node_for(port.id).model_at(index)] = port.building_places[index]
	var found: Variant = null
	var closest: float = CLICK_RADIUS
	for node: Node3D in places:
		var distance: float = camera.unproject_position(node.global_position).distance_to(pointer)
		if distance < closest:
			closest = distance
			found = places[node]
	return found


## Le port ennemi sous le pointeur, ou celui dont un bâtiment y est, ou null.
func _enemy_port_under(camera: Camera3D, pointer: Vector2) -> Port:
	var found: Port = null
	var pixels_per_unit: float = get_viewport().get_visible_rect().size.y / camera.size
	var reach: float = maxf(CLICK_RADIUS, _view.balance().port_radius * pixels_per_unit)
	var closest: float = INF
	for port: Port in _view.ports.values():
		if port.owner_id == _view.player_id:
			continue
		var node: PortNode = _ports.node_for(port.id)
		var reaches: Dictionary[Node3D, float] = {node: reach}
		for index: int in port.buildings.size():
			reaches[node.model_at(index)] = CLICK_RADIUS
		for part: Node3D in reaches:
			var distance: float = camera.unproject_position(part.global_position).distance_to(pointer)
			if distance < minf(closest, reaches[part]):
				closest = distance
				found = port
	return found


func _own_ship_under(camera: Camera3D, pointer: Vector2) -> int:
	var found: int = 0
	var closest: float = Selection.CLICK_RADIUS
	for ship: Ship in _view.own_ships():
		var place: Vector3 = _fleet.node_for(ship.id).global_position
		var distance: float = camera.unproject_position(place).distance_to(pointer)
		if distance < closest:
			closest = distance
			found = ship.id
	return found
