class_name SettlersRow
extends HBoxContainer
## Une unité de colons : ce qu'elle fait et les ressources qu'elle peut récolter.

signal chosen(goods: int)
signal picked

const NOT_CHOSEN: Color = Color(1.0, 1.0, 1.0, 0.4)
const BUTTON_SIZE: Vector2 = Vector2(30, 24)

var _balance := Balance.new()
var _buttons: Dictionary[int, Button] = {}

@onready var _name: Button = $Name
@onready var _status: Label = $Status


func _ready() -> void:
	for goods: int in Goods.ALL:
		var button := Button.new()
		button.icon = GoodsIcon.TEXTURES[goods]
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.theme_type_variation = &"SmallButton"
		button.custom_minimum_size = BUTTON_SIZE
		button.focus_mode = Control.FOCUS_NONE
		button.toggle_mode = true
		button.tooltip_text = GoodsNames.NAMES[goods]
		button.pressed.connect(chosen.emit.bind(goods))
		add_child(button)
		_buttons[goods] = button
	_name.pressed.connect(picked.emit)


func button_for(goods: int) -> Button:
	return _buttons[goods]


## `place` est son rang dans le port. L'unité enfoncée est celle qui bâtira.
func show_name(place: int, settlers: Settlers, is_builder: bool) -> void:
	_name.text = "Colons %d  ·  Niv. %d" % [place, settlers.level]
	_name.tooltip_text = "%s\nClique pour choisir les colons qui bâtiront." % _describe_level(settlers)
	_name.disabled = settlers.is_busy()
	_name.set_pressed_no_signal(is_builder)


func show_settlers(settlers: Settlers, port: Port) -> void:
	for goods: int in _buttons:
		_buttons[goods].visible = goods in port.harvestable
		_buttons[goods].set_pressed_no_signal(goods == settlers.goods)
		_buttons[goods].modulate = Color.WHITE if goods == settlers.goods else NOT_CHOSEN
	_status.text = _describe(settlers)
	_status.tooltip_text = _status.text


func _describe_level(settlers: Settlers) -> String:
	if settlers.level > _balance.settlers_level_experience.size():
		return "Niveau %d (maximum)" % settlers.level
	return "Niveau %d, expérience %d/%d" % [
		settlers.level,
		settlers.experience,
		_balance.settlers_level_experience[settlers.level - 1],
	]


func _describe(settlers: Settlers) -> String:
	if settlers.is_building() and not settlers.is_travelling():
		return "%s dans %s" % [
			Building.NAMES[settlers.building], Countdown.text(settlers.building_time_left)
		]
	if settlers.is_clearing() and not settlers.is_travelling():
		return "Terrain défriché dans %s" % Countdown.text(settlers.clearing_time_left)
	if settlers.goods == Goods.NONE:
		return "Rien à récolter ici"
	if not settlers.is_travelling():
		return "%s : stock plein" % GoodsNames.NAMES[settlers.goods]
	var text: String = "%s dans %s" % [
		GoodsNames.NAMES[settlers.trip_goods], Countdown.text(settlers.time_left)
	]
	if settlers.is_building():
		text += ", puis %s" % Building.NAMES[settlers.building].to_lower()
	elif settlers.is_clearing():
		text += ", puis défrichage"
	elif settlers.goods != settlers.trip_goods:
		text += ", puis %s" % GoodsNames.NAMES[settlers.goods].to_lower()
	return text
