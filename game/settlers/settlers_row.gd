class_name SettlersRow
extends HBoxContainer
## Une unité de colons et ce qu'elle fait.

signal picked

const HINT: String = "Cliquez pour choisir ces colons."

@onready var _name: Button = $Name
@onready var _status: Label = $Status


func _ready() -> void:
	_name.pressed.connect(picked.emit)


## `place` est son rang dans le port.
func show_name(place: int, is_chosen: bool) -> void:
	_name.text = "Colons %d" % place
	_name.tooltip_text = HINT
	_name.set_pressed_no_signal(is_chosen)


## `has_room` : le stock a une place pour le bois qu'elle doit rapporter.
func show_settlers(settlers: Settlers, port: Port, has_room: bool = false) -> void:
	_status.text = _describe(settlers, port, has_room)
	_status.tooltip_text = _status.text


func _describe(settlers: Settlers, port: Port, has_room: bool) -> String:
	if settlers.is_fleeing():
		if settlers.position != port.position:
			return "Attaqués : ils courent au port"
		return "À l'abri : %s" % Countdown.text(settlers.shelter_time)
	if settlers.goods == Goods.NONE:
		return "Aucun arbre à portée"
	if not settlers.is_travelling():
		return "Bois : les arbres repoussent" if has_room else "Bois : stock plein"
	return "Bois dans %s" % Countdown.text(settlers.time_left)
