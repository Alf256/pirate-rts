class_name SettlersRow
extends HBoxContainer
## Une unité de colons : ce qu'elle fait et les ressources qu'elle peut récolter.

signal chosen(goods: int)

const NOT_CHOSEN: Color = Color(1.0, 1.0, 1.0, 0.4)
const BUTTON_SIZE: Vector2 = Vector2(48, 44)

var _balance := Balance.new()
var _buttons: Dictionary[int, Button] = {}

@onready var _status: Label = $Status


func _ready() -> void:
	for goods: int in Goods.ALL:
		var button := Button.new()
		button.icon = GoodsIcon.TEXTURES[goods]
		button.expand_icon = true
		button.custom_minimum_size = BUTTON_SIZE
		button.focus_mode = Control.FOCUS_NONE
		button.toggle_mode = true
		button.tooltip_text = GoodsNames.NAMES[goods]
		button.pressed.connect(chosen.emit.bind(goods))
		add_child(button)
		_buttons[goods] = button


func button_for(goods: int) -> Button:
	return _buttons[goods]


func show_settlers(settlers: Settlers, port: Port) -> void:
	for goods: int in _buttons:
		_buttons[goods].visible = goods in port.harvestable
		_buttons[goods].set_pressed_no_signal(goods == settlers.goods)
		_buttons[goods].modulate = Color.WHITE if goods == settlers.goods else NOT_CHOSEN
	_status.text = "%s\n%s" % [_describe_level(settlers), _describe(settlers)]


func _describe_level(settlers: Settlers) -> String:
	if settlers.level > _balance.settlers_level_experience.size():
		return "Niveau %d (maximum)" % settlers.level
	return "Niveau %d  ·  expérience %d/%d" % [
		settlers.level,
		settlers.experience,
		_balance.settlers_level_experience[settlers.level - 1],
	]


func _describe(settlers: Settlers) -> String:
	if settlers.goods == Goods.NONE:
		return "Rien à récolter ici"
	if not settlers.is_travelling():
		return "%s : stock plein" % GoodsNames.NAMES[settlers.goods]
	var text: String = "%s dans %s" % [
		GoodsNames.NAMES[settlers.trip_goods], Countdown.text(settlers.time_left)
	]
	if settlers.goods != settlers.trip_goods:
		text += ", puis %s" % GoodsNames.NAMES[settlers.goods].to_lower()
	return text
