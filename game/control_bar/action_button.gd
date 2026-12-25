class_name ActionButton
extends Button
## Bouton d'une action, avec son image et son prix. L'infobulle dit son effet, ou
## pourquoi elle n'est pas possible.

signal chosen(order: Order)

const REFUSED: Color = Color(1.0, 1.0, 1.0, 0.55)

var _action: BarAction

@onready var _caption: Label = $Content/Caption
@onready var _icon: TextureRect = $Content/Icon
@onready var _level: Label = $Content/Icon/Level
@onready var _price: GoodsCounts = $Content/Price
@onready var _note: Label = $Content/Note


func _ready() -> void:
	pressed.connect(func() -> void: chosen.emit(_action.order))


func key() -> StringName:
	return _action.key


func show_action(action: BarAction) -> void:
	_action = action
	disabled = not action.refusal.is_empty()
	tooltip_text = action.description()
	_caption.text = action.title
	_level.visible = action.level > 0
	_level.text = "Niv. %d" % action.level
	_icon.texture = action.icon
	_icon.modulate = REFUSED if disabled else Color.WHITE
	_note.visible = not action.note.is_empty()
	_note.text = action.note
	_price.visible = action.note.is_empty()
	var counts: Dictionary[int, String] = {}
	for goods: int in action.price:
		counts[goods] = str(action.price[goods])
	_price.show_counts(counts, action.lacking.keys())
