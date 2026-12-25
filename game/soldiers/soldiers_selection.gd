class_name SoldiersSelection
extends Node3D
## Unité de soldats choisie, entourée au sol. Un clic gauche la choisit ; un clic droit
## l'envoie à cet endroit, ou la fait embarquer sur le navire visé.

## 0 : aucune.
signal chosen(soldiers_id: int)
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

var _view: PlayerView
var _map: SeaMap
var _soldiers: SoldiersDisplay
var _fleet: FleetDisplay
var _chosen_id: int = 0
var _ring: Node3D = RING_SCENE.instantiate()
## Là où va l'unité choisie.
var _target := RangeRing.new()


func setup(map: SeaMap, soldiers: SoldiersDisplay, fleet: FleetDisplay) -> void:
	_map = map
	_soldiers = soldiers
	_fleet = fleet


func _ready() -> void:
	add_child(_ring)
	_ring.hide()
	_target.show_range(TARGET_RADIUS, TARGET_COLOR, 0.25)
	add_child(_target)
	_target.hide()


## Une unité perdue ou embarquée n'est plus choisie.
func show_view(view: PlayerView) -> void:
	_view = view
	var unit: Soldiers = _chosen()
	if _chosen_id != 0 and (unit == null or unit.is_aboard()):
		choose(0)
	_target.visible = unit != null and unit.has_destination
	if _target.visible:
		var height: float = maxf(_map.height_at(unit.destination), 0.0)
		_target.position = MapSpace.to_scene(unit.destination) + Vector3.UP * (height + 0.2)


func choose(soldiers_id: int) -> void:
	if soldiers_id == _chosen_id:
		return
	_chosen_id = soldiers_id
	if soldiers_id == 0:
		_target.hide()
	chosen.emit(soldiers_id)


## Clic gauche qui ne vise aucun navire. Vrai s'il désigne une unité du joueur.
func pick(pointer: Vector2) -> bool:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var pixels_per_unit: float = get_viewport().get_visible_rect().size.y / camera.size
	var closest: float = maxf(CLICK_RADIUS, PICK_RADIUS * pixels_per_unit)
	var found: int = 0
	for unit: Soldiers in _view.soldiers.values():
		var node: SoldiersNode = _soldiers.node_for(unit.id)
		if unit.owner_id != _view.player_id or node == null:
			continue
		var distance: float = camera.unproject_position(node.global_position).distance_to(pointer)
		if distance < closest:
			closest = distance
			found = unit.id
	choose(found)
	return found != 0


func _process(_delta: float) -> void:
	var node: SoldiersNode = _soldiers.node_for(_chosen_id) if _soldiers != null else null
	_ring.visible = node != null
	if node != null:
		_ring.global_position = node.global_position
		var zoom: float = get_viewport().get_camera_3d().size / SignScale.REFERENCE
		_ring.scale = Vector3.ONE * clampf(
			RING_SCALE * zoom, MIN_RING_SCALE, RING_SCALE * SignScale.MAX_FACTOR
		)


func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_RIGHT:
		return
	if _chosen() == null:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	var ship_id: int = _own_ship_under(camera, click.position)
	if ship_id != 0:
		order_given.emit(SoldiersSystem.embark_order(_chosen_id, ship_id))
		return
	# L'hôte refuse la mer et les autres îles, et dit pourquoi.
	var point: Variant = MapSpace.ground_under_pointer(camera, click.position, _map.height_at)
	if point != null:
		order_given.emit(SoldiersSystem.move_order(_chosen_id, point as Vector2))


func _chosen() -> Soldiers:
	return null if _view == null else _view.soldiers.get(_chosen_id)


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
