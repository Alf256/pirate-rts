class_name ShipNameEditor
extends PanelContainer
## Nom du navire sélectionné, que son propriétaire peut changer. Caché si aucun
## ou plusieurs navires sont sélectionnés.

signal order_given(order: Order)

var _view: PlayerView
var _ship_id: int = 0

@onready var _name: LineEdit = $Content/Name
@onready var _rename: Button = $Content/Rename


func _ready() -> void:
	_name.max_length = Balance.new().ship_name_max_length
	_name.text_submitted.connect(func(_text: String) -> void: _submit())
	_rename.pressed.connect(_submit)


func show_view(view: PlayerView) -> void:
	_view = view
	_refresh()


func set_selected(ship_ids: Array[int]) -> void:
	var ship_id: int = ship_ids[0] if ship_ids.size() == 1 else 0
	if ship_id != _ship_id:
		_name.release_focus()
	_ship_id = ship_id
	_refresh()


## Échap abandonne la saisie.
func _input(event: InputEvent) -> void:
	if _name.has_focus() and event.is_action_pressed(&"ui_cancel"):
		_name.release_focus()
		_refresh()
		get_viewport().set_input_as_handled()


## Un clic sur la mer rend le clavier au jeu.
func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and _name.has_focus():
		_name.release_focus()
		_refresh()


func _submit() -> void:
	order_given.emit(NamingSystem.rename_order(_ship_id, _name.text))
	_name.release_focus()


## Pendant la saisie, les vues reçues ne remplacent pas le texte.
func _refresh() -> void:
	var ship: Ship = _view.ships.get(_ship_id) if _view != null else null
	visible = ship != null
	if ship != null and not _name.has_focus() and _name.text != ship.ship_name:
		_name.text = ship.ship_name
