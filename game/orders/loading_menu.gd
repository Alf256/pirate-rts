class_name LoadingMenu
extends PanelContainer
## Choix de la ressource à embarquer, ouvert par un clic droit sur un port. Quand
## le port n'en a qu'une à exporter, l'ordre part sans rien demander.

signal order_given(order: Order)

const BUTTON_SIZE: Vector2 = Vector2(300, 44)

var _view: PlayerView
var _ship_ids: Array[int] = []
var _port_id: int = 0
var _buttons: Dictionary[int, Button] = {}

@onready var _choices: VBoxContainer = $Choices


func _ready() -> void:
	for goods: int in Goods.ALL:
		var button := Button.new()
		button.icon = GoodsIcon.TEXTURES[goods]
		button.expand_icon = true
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = BUTTON_SIZE
		button.focus_mode = Control.FOCUS_NONE
		button.disabled = not Goods.is_exportable(goods)
		button.pressed.connect(_choose.bind(goods))
		_choices.add_child(button)
		_buttons[goods] = button


func show_view(view: PlayerView) -> void:
	_view = view
	if visible:
		_refresh()


func open(ship_ids: Array[int], port_id: int, at: Vector2) -> void:
	_ship_ids = ship_ids.duplicate()
	_port_id = port_id
	var exportable: Array[int] = _view.ports[port_id].offered_goods().filter(Goods.is_exportable)
	if exportable.size() < 2:
		_choose(exportable[0] if exportable.size() == 1 else Goods.NONE)
		return
	_refresh()
	reset_size()
	position = at.min(get_viewport_rect().size - size)


func button_for(goods: int) -> Button:
	return _buttons[goods]


## Un clic ailleurs referme le menu.
func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if visible and click != null and click.pressed:
		hide()


func _refresh() -> void:
	_ship_ids = _ship_ids.filter(func(id: int) -> bool: return _view.ships.has(id))
	var port: Port = _view.ports.get(_port_id)
	visible = port != null and not _ship_ids.is_empty()
	if not visible:
		return
	for goods: int in _buttons:
		_buttons[goods].visible = goods in port.offered_goods()
		_buttons[goods].text = "%s  ·  %s" % [GoodsNames.NAMES[goods], _describe(port, goods)]


func _describe(port: Port, goods: int) -> String:
	if not Goods.is_exportable(goods):
		return "sert à construire"
	if port.stock_of(goods) > 0:
		return "%d en stock" % port.stock_of(goods)
	for unit: Settlers in _view.settlers_of(port.id):
		if goods in [unit.goods, unit.trip_goods]:
			return "attendre la prochaine"
	return "aucun colon n'en récolte"


func _choose(goods: int) -> void:
	hide()
	order_given.emit(LoadingSystem.load_order(_ship_ids, _port_id, goods))
