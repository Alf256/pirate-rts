class_name PortNameEditor
extends LineEdit
## Nom de la colonie, en tête du menu de son port. Un clic dessus permet de le changer :
## Entrée valide, Échap ou un clic ailleurs renonce.

signal order_given(order: Order)

var _port: Port


func _ready() -> void:
	max_length = Balance.new().port_name_max_length
	text_submitted.connect(func(_text: String) -> void: _submit())
	focus_exited.connect(_refresh)


func show_port(port: Port) -> void:
	if _port != null and port != null and _port.id != port.id:
		release_focus()
	_port = port
	_refresh()


func _input(event: InputEvent) -> void:
	if not has_focus():
		return
	var click := event as InputEventMouseButton
	if event.is_action_pressed(&"ui_cancel"):
		release_focus()
		get_viewport().set_input_as_handled()
	elif click != null and click.pressed and not get_global_rect().has_point(click.position):
		release_focus()


func _submit() -> void:
	order_given.emit(NamingSystem.rename_port_order(_port.id, text))
	release_focus()


## Pendant la saisie, les vues reçues ne remplacent pas le texte.
func _refresh() -> void:
	if _port != null and not has_focus() and text != _port.port_name:
		text = _port.port_name
