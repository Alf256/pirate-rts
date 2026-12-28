class_name PointerHover
extends PanelContainer
## Ce que l'on sait de ce qui est sous le pointeur, sur la carte. À côté de lui, comme une
## infobulle. Chaque sorte d'unité a la sienne.

const POINTER_GAP: Vector2 = Vector2(18, 14)

var _view: PlayerView
var _pointer: Vector2
## Faux quand le pointeur est sur l'interface.
var _is_on_map: bool = false
var _text := Label.new()
## Distance au pointeur où l'unité répond encore, en unités de carte.
var _reach: float = SoldiersSelection.PICK_RADIUS


func _init() -> void:
	theme_type_variation = &"TooltipPanel"
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()
	add_child(_text)


func show_view(view: PlayerView) -> void:
	_view = view


## Tout mouvement passe d'abord ici, puis par l'interface, qui garde les siens.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_is_on_map = false


func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		_is_on_map = true
		_pointer = motion.position


func _process(_delta: float) -> void:
	var text: String = _text_under_pointer() if _is_on_map and _view != null else ""
	visible = not text.is_empty()
	if not visible:
		return
	_text.text = text
	reset_size()
	position = (_pointer + POINTER_GAP).min(get_viewport_rect().size - size)


## Ce qu'il faut lire sous le pointeur, ou rien.
func _text_under_pointer() -> String:
	return ""


## Le plus proche du pointeur, à portée de clic, parmi ces lieux de la scène, ou -1.
func _closest(places: Array[Vector3]) -> int:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return -1
	var pixels_per_unit: float = get_viewport_rect().size.y / camera.size
	var closest: float = maxf(SoldiersSelection.CLICK_RADIUS, _reach * pixels_per_unit)
	var found: int = -1
	for index: int in places.size():
		var distance: float = camera.unproject_position(places[index]).distance_to(_pointer)
		if distance < closest:
			closest = distance
			found = index
	return found
