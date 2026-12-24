class_name MatchCamera
extends Camera3D
## Vue isométrique centrée sur un point de la carte. Se déplace avec les flèches,
## ZQSD, les bords de l'écran ou le clic du milieu ; la molette zoome.

const OFFSET: Vector3 = Vector3(400.0, 400.0, 400.0)
const MIN_SIZE: float = 5.0
const MAX_SIZE: float = 320.0
const ZOOM_STEP: float = 1.2
## Part du zoom demandé rattrapée en une seconde, pour un mouvement doux.
const ZOOM_SPEED: float = 11.0
## Marge devant et derrière le sol visible, pour les sommets et les mâts.
const DEPTH_MARGIN: float = 45.0
## Part de la hauteur visible parcourue en une seconde.
const PAN_SPEED: float = 0.9
const SCREEN_EDGE: float = 6.0
const LEFT_KEYS: Array[Key] = [KEY_A, KEY_LEFT]
const RIGHT_KEYS: Array[Key] = [KEY_D, KEY_RIGHT]
const UP_KEYS: Array[Key] = [KEY_W, KEY_UP]
const DOWN_KEYS: Array[Key] = [KEY_S, KEY_DOWN]

var _bounds: Rect2 = SeaMap.open_sea().bounds
var _center: Vector2 = Vector2.ZERO
var _wanted_size: float = 0.0
var _zoom_pointer: Vector2 = Vector2.ZERO
## Part de la hauteur de l'écran cachée par les barres du haut et du bas.
var _covered_top: float = 0.0
var _covered_bottom: float = 0.0
## Faux tant que la souris n'est pas entrée dans la fenêtre.
var _pointer_inside: bool = false


func limit_to(bounds: Rect2) -> void:
	_bounds = bounds
	look_at_map(_center)


## Centre la vue entre les deux barres de l'interface, dont voici les hauteurs.
func fit_between(top: float, bottom: float) -> void:
	var height: float = get_viewport().get_visible_rect().size.y
	_covered_top = top / height
	_covered_bottom = bottom / height
	look_at_map(_center)


func look_at_map(point: Vector2) -> void:
	_center = point.clamp(_bounds.position, _bounds.end)
	_place_between_bars()
	var center: Vector3 = MapSpace.to_scene(_center)
	look_at_from_position(center + OFFSET, center)
	_fit_depth()


func center() -> Vector2:
	return _center


## De la carte vers le plan de l'écran : X vers la droite, Y vers le bas.
static func screen_from_map() -> Transform2D:
	var down := Vector2(OFFSET.x, OFFSET.z).normalized()
	var right := Vector2(down.y, -down.x)
	# La mer est vue en biais : une même distance y paraît plus courte en hauteur.
	down *= OFFSET.normalized().y
	return Transform2D(Vector2(right.x, down.x), Vector2(right.y, down.y), Vector2.ZERO)


## Partie de la mer affichée, dans le plan de l'écran.
func visible_area() -> Rect2:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var visible_height: float = size * (1.0 - _covered_top - _covered_bottom)
	var area := Vector2(size * screen.x / screen.y, visible_height)
	return Rect2(screen_from_map() * _center - area / 2.0, area)


func _process(delta: float) -> void:
	if _wanted_size > 0.0:
		_approach_zoom(delta)
	var direction: Vector2 = _keyboard_direction() + _screen_edge_direction()
	if direction != Vector2.ZERO:
		_pan(direction.limit_length() * PAN_SPEED * size * delta)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_pointer_inside = false


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_pointer_inside = true


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and motion.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
		_pan(-motion.relative * size / get_viewport().get_visible_rect().size.y)
		return
	var click := event as InputEventMouseButton
	if click == null or not click.pressed:
		return
	if click.button_index == MOUSE_BUTTON_WHEEL_UP:
		_ask_zoom(1.0 / ZOOM_STEP, click.position)
	elif click.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_ask_zoom(ZOOM_STEP, click.position)


func _ask_zoom(factor: float, pointer: Vector2) -> void:
	var from: float = _wanted_size if _wanted_size > 0.0 else size
	_wanted_size = clampf(from * factor, MIN_SIZE, MAX_SIZE)
	_zoom_pointer = pointer


func _approach_zoom(delta: float) -> void:
	var next: float = size * pow(_wanted_size / size, minf(ZOOM_SPEED * delta, 1.0))
	if absf(next / _wanted_size - 1.0) < 0.002:
		next = _wanted_size
		_wanted_size = 0.0
	_zoom_to(next, _zoom_pointer)


## Zoome en gardant sous le pointeur le même point de la carte.
func _zoom_to(new_size: float, pointer: Vector2) -> void:
	var before: Variant = MapSpace.under_pointer(self, pointer)
	size = new_size
	_place_between_bars()
	_fit_depth()
	var after: Variant = MapSpace.under_pointer(self, pointer)
	if before != null and after != null:
		look_at_map(_center + (before as Vector2) - (after as Vector2))


## Ne garde que la profondeur utile : les ombres y gagnent en finesse, et rien
## n'est dessiné pour des arbres hors de l'écran.
func _fit_depth() -> void:
	var direction: Vector3 = OFFSET.normalized()
	var reach: float = (size / 2.0 + absf(v_offset)) * Vector2(direction.x, direction.z).length() / direction.y
	near = maxf(OFFSET.length() - reach - DEPTH_MARGIN, 0.05)
	far = OFFSET.length() + reach + DEPTH_MARGIN


func _place_between_bars() -> void:
	v_offset = (_covered_top - _covered_bottom) / 2.0 * size


## Déplacement exprimé dans le plan de l'écran, en unités de carte.
func _pan(screen_offset: Vector2) -> void:
	look_at_map(_center + screen_from_map().affine_inverse() * screen_offset)


## Écrire un texte ne déplace pas la caméra.
func _keyboard_direction() -> Vector2:
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return Vector2.ZERO
	return Vector2(
		_any_pressed(RIGHT_KEYS) - _any_pressed(LEFT_KEYS),
		_any_pressed(DOWN_KEYS) - _any_pressed(UP_KEYS)
	)


## Touches physiques : WASD sur un clavier QWERTY est ZQSD sur un AZERTY.
func _any_pressed(keys: Array[Key]) -> int:
	for key: Key in keys:
		if Input.is_physical_key_pressed(key):
			return 1
	return 0


func _screen_edge_direction() -> Vector2:
	if not _pointer_inside:
		return Vector2.ZERO
	var pointer: Vector2 = get_viewport().get_mouse_position()
	var screen: Vector2 = get_viewport().get_visible_rect().size
	return Vector2(
		int(pointer.x >= screen.x - SCREEN_EDGE) - int(pointer.x <= SCREEN_EDGE),
		int(pointer.y >= screen.y - SCREEN_EDGE) - int(pointer.y <= SCREEN_EDGE)
	)
