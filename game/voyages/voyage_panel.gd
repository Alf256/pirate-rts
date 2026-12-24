class_name VoyagePanel
extends VBoxContainer
## Navires du joueur en Europe. Cliquer sur l'un d'eux montre le bord Europe ; le
## clic suivant sur la carte choisit où il reviendra.

signal order_given(order: Order)
signal shown_on_map(point: Vector2)

const SHIP_ICON: Texture2D = preload("res://assets/hud/ship.png")
const ICON_WIDTH: int = 36

var _buttons: Dictionary[int, Button] = {}
var _return_points: Dictionary[int, Vector2] = {}
## Navire dont le joueur choisit le retour, ou 0.
var _choosing_id: int = 0

@onready var _hint: Label = $Hint


func show_view(view: PlayerView) -> void:
	for ship_id: int in _buttons.keys():
		if not view.voyages.has(ship_id):
			_buttons[ship_id].queue_free()
			_buttons.erase(ship_id)
			_return_points.erase(ship_id)
			if ship_id == _choosing_id:
				_choose(0)
	for voyage: Voyage in view.voyages.values():
		var ship_id: int = voyage.ship.id
		if not _buttons.has(ship_id):
			_add_button(ship_id)
		_return_points[ship_id] = voyage.return_point
		_buttons[ship_id].text = "Navire en Europe · retour dans %s" % (
			Countdown.text(voyage.time_left)
		)


func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if _choosing_id == 0 or click == null or not click.pressed:
		return
	if click.button_index not in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		return
	# Ce clic ne doit ni changer la sélection ni déplacer un navire.
	get_viewport().set_input_as_handled()
	var point: Variant = MapSpace.under_pointer(get_viewport().get_camera_3d(), click.position)
	if point != null:
		order_given.emit(VoyageSystem.return_point_order(_choosing_id, point as Vector2))
	_choose(0)


func _add_button(ship_id: int) -> void:
	var button := Button.new()
	button.toggle_mode = true
	button.icon = SHIP_ICON
	button.add_theme_constant_override(&"icon_max_width", ICON_WIDTH)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(_on_button_pressed.bind(ship_id))
	add_child(button)
	_buttons[ship_id] = button


func _on_button_pressed(ship_id: int) -> void:
	_choose(0 if ship_id == _choosing_id else ship_id)
	if _choosing_id != 0:
		shown_on_map.emit(_return_points[ship_id])


func _choose(ship_id: int) -> void:
	_choosing_id = ship_id
	_hint.visible = ship_id != 0
	for other_id: int in _buttons:
		_buttons[other_id].set_pressed_no_signal(other_id == ship_id)
