class_name MatchCamera
extends Camera3D
## Vue isométrique centrée sur un point de la carte. Se déplace avec les flèches, ZQSD ou
## les bords de l'écran ; la molette zoome. Glisser avec le clic du milieu la fait tourner
## autour de ce point, et une touche la remet au nord.

## Du point regardé vers la caméra, tant qu'elle n'a pas tourné.
const OFFSET: Vector3 = Vector3(600.0, 600.0, 600.0)
const MIN_SIZE: float = 5.0
const MAX_SIZE: float = 480.0
const ZOOM_STEP: float = 1.2
## Part du zoom demandé rattrapée en une seconde, pour un mouvement doux.
const ZOOM_SPEED: float = 11.0
## Place gardée au-dessus du sol pour ce qui s'y dresse : arbres, toits, mâts, oiseaux.
const HEADROOM: float = 26.0
## Pas de la grille où se lit la hauteur du sol affiché.
const GROUND_STEP: float = 6.0
## Au-delà, l'écran montre assez de carte pour contenir une montagne entière.
const WIDEST_CLOSE_VIEW: float = 60.0
## La profondeur change par paliers : les ombres ne tremblent pas quand la vue glisse.
const DEPTH_STEP: float = 12.0
## Part de la hauteur visible parcourue en une seconde.
const PAN_SPEED: float = 0.9
const SCREEN_EDGE: float = 6.0
## Angle parcouru en traversant tout l'écran avec la souris.
const TURN_PER_SCREEN: float = PI
## Part du retour au nord faite en une seconde, pour un mouvement doux.
const NORTH_SPEED: float = 9.0
const NORTH_KEY: Key = KEY_N
## Donne aux shaders la droite de l'écran sur la carte, puis le décalage qui garde leurs
## motifs en place quand la vue tourne.
const VIEW_TURN: StringName = &"view_turn"
const LEFT_KEYS: Array[Key] = [KEY_A, KEY_LEFT]
const RIGHT_KEYS: Array[Key] = [KEY_D, KEY_RIGHT]
const UP_KEYS: Array[Key] = [KEY_W, KEY_UP]
const DOWN_KEYS: Array[Key] = [KEY_S, KEY_DOWN]

var _bounds: Rect2 = SeaMap.open_sea().bounds
var _center: Vector2 = Vector2.ZERO
## Angle dont la vue a tourné, 0 au nord.
var _yaw: float = 0.0
var _is_going_north: bool = false
var _pattern_shift: Vector2 = Vector2.ZERO
var _wanted_size: float = 0.0
var _zoom_pointer: Vector2 = Vector2.ZERO
## Part de la hauteur de l'écran cachée par la barre du haut.
var _covered_top: float = 0.0
## Faux tant que la souris n'est pas entrée dans la fenêtre.
var _pointer_inside: bool = false
var _map: SeaMap
## Hauteurs déjà lues, par case de la grille.
var _ground: Dictionary[Vector2i, float] = {}


func limit_to(bounds: Rect2) -> void:
	_bounds = bounds
	look_at_map(_center)


## Donne le relief : la profondeur se resserre autour de ce que l'écran montre.
func show_ground(map: SeaMap) -> void:
	_map = map
	_ground.clear()
	_fit_depth()


## Centre la vue sous la barre du haut, dont voici la hauteur.
func fit_below(bar_height: float) -> void:
	_covered_top = bar_height / get_viewport().get_visible_rect().size.y
	look_at_map(_center)


func look_at_map(point: Vector2) -> void:
	_center = point.clamp(_bounds.position, _bounds.end)
	_place_below_bar()
	var center: Vector3 = MapSpace.to_scene(_center)
	look_at_from_position(center + OFFSET.rotated(Vector3.UP, _yaw), center)
	_fit_depth()


func center() -> Vector2:
	return _center


func yaw() -> float:
	return _yaw


## Tourne la vue autour du point regardé.
func turn_to(new_yaw: float) -> void:
	var before: Vector2 = _flat_axes(_yaw) * _center
	_yaw = wrapf(new_yaw, -PI, PI)
	_pattern_shift += before - _flat_axes(_yaw) * _center
	look_at_map(_center)
	_tell_shaders()


## De la carte vers le plan de l'écran : X vers la droite, Y vers le bas.
func screen_from_map() -> Transform2D:
	return screen_at(_yaw)


## La même chose pour une vue tournée de cet angle.
static func screen_at(turn: float) -> Transform2D:
	var down: Vector2 = _down_at(turn)
	var right := Vector2(down.y, -down.x)
	# La mer est vue en biais : une même distance y paraît plus courte en hauteur.
	down *= OFFSET.normalized().y
	return Transform2D(Vector2(right.x, down.x), Vector2(right.y, down.y), Vector2.ZERO)


## La même chose vue d'en haut, sans l'aplatissement de la vue : pour la boussole.
static func flat_at(turn: float) -> Transform2D:
	return _flat_axes(turn)


## Bas de l'écran, à plat sur la carte.
static func _down_at(turn: float) -> Vector2:
	return Vector2(OFFSET.x, OFFSET.z).normalized().rotated(-turn)


## Droite et bas de l'écran, à plat sur la carte, sans l'aplatissement de la vue.
static func _flat_axes(turn: float) -> Transform2D:
	var down: Vector2 = _down_at(turn)
	return Transform2D(Vector2(down.y, down.x), Vector2(-down.x, down.y), Vector2.ZERO)


func _tell_shaders() -> void:
	var down: Vector2 = _down_at(_yaw)
	RenderingServer.global_shader_parameter_set(
		VIEW_TURN, Vector4(down.y, -down.x, _pattern_shift.x, _pattern_shift.y)
	)


## Les shaders servent aussi hors d'une partie, sous l'angle de départ.
func _exit_tree() -> void:
	_yaw = 0.0
	_pattern_shift = Vector2.ZERO
	_tell_shaders()


## Partie de la mer affichée, dans le plan de l'écran.
func visible_area() -> Rect2:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var visible_height: float = size * (1.0 - _covered_top)
	var area := Vector2(size * screen.x / screen.y, visible_height)
	return Rect2(screen_from_map() * _center - area / 2.0, area)


func _process(delta: float) -> void:
	if _wanted_size > 0.0:
		_approach_zoom(delta)
	if _is_going_north:
		_approach_north(delta)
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
		_is_going_north = false
		turn_to(_yaw - motion.relative.x / get_viewport().get_visible_rect().size.x * TURN_PER_SCREEN)
		return
	var key := event as InputEventKey
	if key != null and key.pressed and key.physical_keycode == NORTH_KEY:
		_is_going_north = true
		get_viewport().set_input_as_handled()
		return
	var click := event as InputEventMouseButton
	if click == null or not click.pressed:
		return
	if click.button_index == MOUSE_BUTTON_WHEEL_UP:
		_ask_zoom(1.0 / ZOOM_STEP, click.position)
	elif click.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_ask_zoom(ZOOM_STEP, click.position)


## Par le chemin le plus court.
func _approach_north(delta: float) -> void:
	var next: float = _yaw * (1.0 - minf(NORTH_SPEED * delta, 1.0))
	_is_going_north = absf(next) > 0.002
	turn_to(next if _is_going_north else 0.0)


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
	_place_below_bar()
	_fit_depth()
	var after: Variant = MapSpace.under_pointer(self, pointer)
	if before != null and after != null:
		look_at_map(_center + (before as Vector2) - (after as Vector2))


## Ne garde que la profondeur utile. La carte des ombres couvre toute cette profondeur :
## trop grande, elle fait baver les ombres au pied de tout ce qui se voit de près.
func _fit_depth() -> void:
	var direction: Vector3 = OFFSET.normalized()
	var reach: float = (size / 2.0 + absf(v_offset)) * Vector2(direction.x, direction.z).length() / direction.y
	var top: float = ceilf(highest_ground_in_view() / DEPTH_STEP) * DEPTH_STEP + HEADROOM
	near = maxf(OFFSET.length() - reach - top / direction.y, 0.05)
	far = OFFSET.length() + reach - Relief.SEABED / direction.y


## Hauteur du plus haut sol affiché, 0 en pleine mer. Une montagne au premier plan compte,
## même si son pied est plus bas que l'écran.
func highest_ground_in_view() -> float:
	if _map == null or size > WIDEST_CLOSE_VIEW:
		return Relief.PEAK_HEIGHT
	var direction: Vector3 = OFFSET.normalized()
	var rise: float = Vector2(direction.x, direction.z).length()
	var view: Rect2 = visible_area().grow(GROUND_STEP)
	var to_map: Transform2D = screen_from_map().affine_inverse()
	var highest: float = 0.0
	var y: float = view.position.y
	while y < view.end.y + Relief.PEAK_HEIGHT * rise:
		var x: float = view.position.x
		while x < view.end.x:
			var height: float = _ground_height(to_map * Vector2(x, y))
			if height > highest and y - height * rise < view.end.y:
				highest = height
			x += GROUND_STEP
		# La mer est vue en biais : le même pas y est plus court à l'écran.
		y += GROUND_STEP * direction.y
	return highest


func _ground_height(point: Vector2) -> float:
	var cell := Vector2i((point / GROUND_STEP).round())
	if not _ground.has(cell):
		_ground[cell] = _map.height_at(Vector2(cell) * GROUND_STEP)
	return _ground[cell]


func _place_below_bar() -> void:
	v_offset = _covered_top / 2.0 * size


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
	# En tournant la vue, le pointeur touche souvent un bord.
	if not _pointer_inside or Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):
		return Vector2.ZERO
	var pointer: Vector2 = get_viewport().get_mouse_position()
	var screen: Vector2 = get_viewport().get_visible_rect().size
	return Vector2(
		int(pointer.x >= screen.x - SCREEN_EDGE) - int(pointer.x <= SCREEN_EDGE),
		int(pointer.y >= screen.y - SCREEN_EDGE) - int(pointer.y <= SCREEN_EDGE)
	)
