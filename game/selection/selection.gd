class_name Selection
extends Control
## Navires du joueur qui recevront le prochain ordre. Clic gauche sur un navire,
## ou rectangle autour de plusieurs ; Maj ajoute à la sélection.

signal changed(ship_ids: Array[int])
## Clic sans Maj sur un navire : le reste de la sélection est à lâcher.
signal replaced
## Clic qui ne vise aucun navire. Avec Maj, `is_adding` : ce qui est choisi le reste.
signal missed(pointer: Vector2, is_adding: bool)
## Rectangle tracé, une fois ses navires choisis.
signal framed(rectangle: Rect2, is_adding: bool)

const RING_SCENE: PackedScene = preload("res://game/selection/selection_ring.tscn")
## En dessous, un glissement de la souris reste un clic.
const DRAG_THRESHOLD: float = 6.0
## Le cercle suit le zoom : il signale un navire même vu de loin.
const RING_SCALE: float = 0.8
const CLICK_RADIUS: float = 28.0
const FILL_COLOR: Color = Color(1.0, 0.9, 0.6, 0.12)
const BORDER_COLOR: Color = Color(1.0, 0.9, 0.6, 0.9)

var _fleet: FleetDisplay
var _own_ship_ids: Array[int] = []
var _rings: Dictionary[int, Node3D] = {}
var _pressed: bool = false
var _press_position: Vector2
var _pointer: Vector2


func setup(fleet: FleetDisplay) -> void:
	_fleet = fleet


func selected_ids() -> Array[int]:
	return _rings.keys()


func clear() -> void:
	_select([])


## Un navire perdu ou capturé quitte la sélection.
func show_view(view: PlayerView) -> void:
	_own_ship_ids.clear()
	for ship: Ship in view.own_ships():
		# Sur sa cale, il n'obéit pas encore.
		if ship.launching == null:
			_own_ship_ids.append(ship.id)
	var kept: Array[int] = selected_ids().filter(
		func(id: int) -> bool: return _own_ship_ids.has(id)
	)
	if kept.size() != _rings.size():
		_select(kept)


func _process(_delta: float) -> void:
	for ship_id: int in _rings:
		_rings[ship_id].global_position = _fleet.node_for(ship_id).global_position


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and _pressed:
		_pointer = motion.position
		queue_redraw()
		return
	var click := event as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT:
		return
	_pointer = click.position
	if click.pressed:
		_pressed = true
		_press_position = click.position
	elif _pressed:
		_pressed = false
		queue_redraw()
		var hit: Array[int] = _ships_in_rectangle() if _is_dragging() else _ship_under_pointer()
		var is_miss: bool = hit.is_empty()
		if click.shift_pressed:
			for ship_id: int in selected_ids():
				if not hit.has(ship_id):
					hit.append(ship_id)
		_select(hit)
		if _is_dragging():
			framed.emit(_rectangle(), click.shift_pressed)
		elif is_miss:
			missed.emit(_pointer, click.shift_pressed)
		elif not click.shift_pressed:
			replaced.emit()


func _draw() -> void:
	if _pressed and _is_dragging():
		draw_rect(_rectangle(), FILL_COLOR)
		draw_rect(_rectangle(), BORDER_COLOR, false, 1.5)


func _select(ship_ids: Array[int]) -> void:
	for ship_id: int in selected_ids():
		if not ship_ids.has(ship_id):
			_rings[ship_id].queue_free()
			_rings.erase(ship_id)
	for ship_id: int in ship_ids:
		if not _rings.has(ship_id):
			var ring := Node3D.new()
			var circle: Node3D = RING_SCENE.instantiate()
			circle.scale = Vector3.ONE * RING_SCALE
			ring.add_child(circle)
			_fleet.add_child(ring)
			ring.global_position = _fleet.node_for(ship_id).global_position
			SignScale.follow(ring, [circle])
			_rings[ship_id] = ring
	changed.emit(selected_ids())


func _ships_in_rectangle() -> Array[int]:
	var found: Array[int] = []
	for ship_id: int in _own_ship_ids:
		if _rectangle().has_point(_on_screen(ship_id)):
			found.append(ship_id)
	return found


func _ship_under_pointer() -> Array[int]:
	var found: Array[int] = []
	var closest: float = CLICK_RADIUS
	for ship_id: int in _own_ship_ids:
		var distance: float = _on_screen(ship_id).distance_to(_pointer)
		if distance < closest:
			closest = distance
			found = [ship_id]
	return found


func _on_screen(ship_id: int) -> Vector2:
	return get_viewport().get_camera_3d().unproject_position(
		_fleet.node_for(ship_id).global_position
	)


func _is_dragging() -> bool:
	return _press_position.distance_to(_pointer) > DRAG_THRESHOLD


func _rectangle() -> Rect2:
	return Rect2(_press_position, _pointer - _press_position).abs()
