class_name SoldiersHover
extends PanelContainer
## Ce que l'on sait de l'unité à terre sous le pointeur, à soi ou à un ennemi : combien ils
## sont, leur sorte et leur niveau. À côté du pointeur, comme une infobulle.

const POINTER_GAP: Vector2 = Vector2(18, 14)

var _soldiers: SoldiersDisplay
var _view: PlayerView
var _pointer: Vector2
## Faux quand le pointeur est sur l'interface.
var _is_on_map: bool = false
var _text := Label.new()


func _init() -> void:
	theme_type_variation = &"TooltipPanel"
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()
	add_child(_text)


func setup(soldiers: SoldiersDisplay) -> void:
	_soldiers = soldiers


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
	var unit: Soldiers = _unit_under_pointer() if _is_on_map and _view != null else null
	visible = unit != null
	if not visible:
		return
	_text.text = describe(unit, _view)
	reset_size()
	position = (_pointer + POINTER_GAP).min(get_viewport_rect().size - size)


## « 6 mousquetaires  ·  Niv. 2 »
static func describe(unit: Soldiers, view: PlayerView) -> String:
	var text: String = Soldiers.describe(
		unit.count, view.players[unit.owner_id].faction, unit.weapon
	)
	return text if unit.level == 1 else text + "  ·  Niv. %d" % unit.level


func _unit_under_pointer() -> Soldiers:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return null
	var pixels_per_unit: float = get_viewport_rect().size.y / camera.size
	var closest: float = maxf(
		SoldiersSelection.CLICK_RADIUS, SoldiersSelection.PICK_RADIUS * pixels_per_unit
	)
	var found: Soldiers = null
	for unit: Soldiers in _view.soldiers.values():
		var node: SoldiersNode = _soldiers.node_for(unit.id)
		if node == null:
			continue
		var distance: float = camera.unproject_position(node.global_position).distance_to(_pointer)
		if distance < closest:
			closest = distance
			found = unit
	return found
