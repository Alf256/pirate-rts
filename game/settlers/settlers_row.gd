class_name SettlersRow
extends HBoxContainer
## Une unité de colons : ce qu'elle fait et les ressources qu'elle peut récolter.

signal chosen(goods: int)
signal picked

const NOT_CHOSEN: Color = Color(1.0, 1.0, 1.0, 0.4)
## Ce qui manque quand des colons attendent malgré une place dans le stock.
const REGROWING: Dictionary[int, String] = {
	Goods.WOOD: "les arbres repoussent",
	Goods.FURS: "attend le gibier",
}
const BUTTON_SIZE: Vector2 = Vector2(30, 24)

var _balance := Balance.new()
var _buttons: Dictionary[int, Button] = {}

@onready var _name: Button = $Name
@onready var _status: Label = $Status


func _ready() -> void:
	for goods: int in Goods.NATURAL:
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


## `place` est son rang dans le port.
func show_name(place: int, settlers: Settlers, is_chosen: bool) -> void:
	_name.text = "Colons %d  ·  Niv. %d" % [place, settlers.level]
	_name.tooltip_text = "%s\nClique pour choisir ces colons." % _describe_level(settlers)
	_name.set_pressed_no_signal(is_chosen)


## `has_room` : le stock a une place pour ce qu'elle doit rapporter.
## `to_open` : ressources dont l'exploitation reste à bâtir.
func show_settlers(
	settlers: Settlers, port: Port, has_room: bool = false, to_open: Array[int] = []
) -> void:
	for goods: int in _buttons:
		_buttons[goods].disabled = goods in to_open
		_buttons[goods].visible = goods in port.harvestable
		_buttons[goods].set_pressed_no_signal(goods == settlers.goods)
		_buttons[goods].modulate = Color.WHITE if goods == settlers.goods else NOT_CHOSEN
		_buttons[goods].tooltip_text = GoodsNames.NAMES[goods] if goods not in to_open else (
			"%s\n%s" % [GoodsNames.NAMES[goods], OpeningSystem.explain(goods)]
		)
	_status.text = _describe(settlers, port, has_room)
	_status.tooltip_text = _status.text


func _describe_level(settlers: Settlers) -> String:
	if settlers.level > _balance.settlers_level_experience.size():
		return "Niveau %d (maximum)" % settlers.level
	return "Niveau %d, expérience %d/%d" % [
		settlers.level,
		settlers.experience,
		_balance.settlers_level_experience[settlers.level - 1],
	]


## Bâtiment en chantier, ou niveau visé par une amélioration.
func _work_name(settlers: Settlers, port: Port) -> String:
	if settlers.is_opening:
		return Deposit.EXPLOITATIONS[settlers.opening_goods]
	if settlers.building != Building.NONE:
		return Building.NAMES[settlers.building]
	if settlers.is_lighting:
		return "Feu de port"
	var index: int = port.building_at(settlers.building_place)
	if settlers.is_repairing:
		return "Réparation" if index < 0 else "%s à réparer" % Building.NAMES[port.buildings[index]]
	if index < 0:
		return "Port niv. %d" % (port.level + 1)
	return "%s niv. %d" % [Building.NAMES[port.buildings[index]], port.building_levels[index] + 1]


func _describe(settlers: Settlers, port: Port, has_room: bool) -> String:
	if settlers.is_fleeing():
		if settlers.position != port.position:
			return "Attaqués : ils courent au port"
		return "À l'abri : %s" % Countdown.text(settlers.shelter_time)
	if settlers.is_building() and not settlers.is_travelling():
		return "%s dans %s" % [
			_work_name(settlers, port), Countdown.text(settlers.building_time_left)
		]
	if settlers.goods == Goods.NONE:
		return "Rien à récolter ici"
	if OpeningSystem.is_wild(port, settlers.goods):
		return "%s : attend le chantier" % GoodsNames.NAMES[settlers.goods]
	if not settlers.is_travelling() and has_room and REGROWING.has(settlers.goods):
		return "%s : %s" % [GoodsNames.NAMES[settlers.goods], REGROWING[settlers.goods]]
	if not settlers.is_travelling():
		return "%s : stock plein" % GoodsNames.NAMES[settlers.goods]
	var text: String = "%s dans %s" % [
		GoodsNames.NAMES[settlers.trip_goods], Countdown.text(settlers.time_left)
	]
	if settlers.is_building():
		text += ", puis %s" % _work_name(settlers, port).to_lower()
	elif settlers.goods != settlers.trip_goods:
		text += ", puis %s" % GoodsNames.NAMES[settlers.goods].to_lower()
	return text
