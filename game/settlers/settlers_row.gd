class_name SettlersRow
extends HBoxContainer
## Une unité de colons : ce qu'elle fait, les ressources qu'elle peut récolter et
## les bâtiments qu'elle peut construire.

signal chosen(goods: int)
signal building_chosen(building: int)

const NOT_CHOSEN: Color = Color(1.0, 1.0, 1.0, 0.4)
const BUTTON_SIZE: Vector2 = Vector2(48, 44)

var _balance := Balance.new()
var _buttons: Dictionary[int, Button] = {}
var _build := MenuButton.new()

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
	_build.text = "Bâtir"
	_build.flat = false
	_build.custom_minimum_size = BUTTON_SIZE
	add_child(_build)
	var menu: PopupMenu = _build.get_popup()
	for building: int in Building.ALL:
		menu.add_item(Building.NAMES[building], building)
		menu.set_item_tooltip(menu.get_item_index(building), _describe_effect(building))
	menu.id_pressed.connect(building_chosen.emit)


func build_menu() -> PopupMenu:
	return _build.get_popup()


func button_for(goods: int) -> Button:
	return _buttons[goods]


func show_settlers(settlers: Settlers, view: PlayerView) -> void:
	var port: Port = view.ports[settlers.port_id]
	for goods: int in _buttons:
		_buttons[goods].visible = goods in port.harvestable
		_buttons[goods].set_pressed_no_signal(goods == settlers.goods)
		_buttons[goods].modulate = Color.WHITE if goods == settlers.goods else NOT_CHOSEN
	_status.text = "%s\n%s" % [_describe_level(settlers), _describe(settlers)]
	_build.disabled = settlers.is_building()
	for building: int in Building.ALL:
		_show_offer(building, port, view)


## Le prix, ou la raison pour laquelle ce bâtiment n'est pas possible.
func _show_offer(building: int, port: Port, view: PlayerView) -> void:
	var cost: Dictionary[int, int] = Cost.for_faction(
		_balance.building_cost(building), view.players[port.owner_id].faction
	)
	var lacking: Dictionary[int, int] = Cost.missing(view.own_ports(), cost)
	var is_underway: bool = view.settlers_of(port.id).any(
		func(unit: Settlers) -> bool: return unit.building == building
	)
	var details: String = Cost.text(cost)
	if port.has_building(building):
		details = "déjà construit"
	elif is_underway:
		details = "en chantier"
	elif not lacking.is_empty():
		details += " (il manque %s)" % Cost.text(lacking)
	var index: int = build_menu().get_item_index(building)
	build_menu().set_item_text(index, "%s : %s" % [Building.NAMES[building], details])
	build_menu().set_item_disabled(
		index, port.has_building(building) or is_underway or not lacking.is_empty()
	)


func _describe_effect(building: int) -> String:
	match building:
		Building.WAREHOUSE:
			return "%d places de plus pour chaque ressource" % _balance.warehouse_stockpile
		Building.SHIPYARD:
			return "Un navire en %s au lieu de %s" % [
				Countdown.text(_balance.shipyard_build_time),
				Countdown.text(_balance.ship_build_time),
			]
	return "Un canon de plus pour défendre le port"


func _describe_level(settlers: Settlers) -> String:
	if settlers.level > _balance.settlers_level_experience.size():
		return "Niveau %d (maximum)" % settlers.level
	return "Niveau %d  ·  expérience %d/%d" % [
		settlers.level,
		settlers.experience,
		_balance.settlers_level_experience[settlers.level - 1],
	]


func _describe(settlers: Settlers) -> String:
	if settlers.is_building() and not settlers.is_travelling():
		return "%s dans %s" % [
			Building.NAMES[settlers.building], Countdown.text(settlers.building_time_left)
		]
	if settlers.goods == Goods.NONE:
		return "Rien à récolter ici"
	if not settlers.is_travelling():
		return "%s : stock plein" % GoodsNames.NAMES[settlers.goods]
	var text: String = "%s dans %s" % [
		GoodsNames.NAMES[settlers.trip_goods], Countdown.text(settlers.time_left)
	]
	if settlers.is_building():
		text += ", puis %s" % Building.NAMES[settlers.building].to_lower()
	elif settlers.goods != settlers.trip_goods:
		text += ", puis %s" % GoodsNames.NAMES[settlers.goods].to_lower()
	return text
