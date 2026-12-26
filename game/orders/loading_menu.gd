class_name LoadingMenu
extends PanelContainer
## Choix de la ressource à embarquer, ouvert par un clic droit sur un port. Quand
## le port n'en a qu'une à exporter, l'ordre part sans rien demander. Un baleinier peut aussi
## prendre du bois pour ses baleinières.

signal order_given(order: Order)

const BUTTON_SIZE: Vector2 = Vector2(300, 44)

var _view: PlayerView
var _ship_ids: Array[int] = []
var _port_id: int = 0
var _buttons: Dictionary[int, Button] = {}

@onready var _choices: VBoxContainer = $Choices


func _ready() -> void:
	for goods: int in Goods.EXPORTED + [Goods.WOOD]:
		var button := Button.new()
		button.icon = GoodsIcon.TEXTURES[goods]
		button.expand_icon = true
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = BUTTON_SIZE
		button.focus_mode = Control.FOCUS_NONE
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
	var choices: Array[int] = _choices_at(_view.ports[port_id])
	# Le bois sert à réparer : on ne le prend jamais sans l'avoir choisi.
	if choices.size() < 2 and Goods.WOOD not in choices:
		_choose(choices[0] if choices.size() == 1 else Goods.NONE)
		return
	_refresh()
	reset_size()
	position = at.min(get_viewport_rect().size - size)


## Rien pour une ressource qu'aucun navire n'embarque.
func button_for(goods: int) -> Button:
	return _buttons.get(goods)


## Un clic ailleurs referme le menu.
func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if visible and click != null and click.pressed:
		hide()


func _refresh() -> void:
	_ship_ids = _ship_ids.filter(func(id: int) -> bool: return _view.ships.has(id))
	var port: Port = _view.ports.get(_port_id)
	visible = port != null and port.owner_id == _view.player_id and not _ship_ids.is_empty()
	if not visible:
		return
	var choices: Array[int] = _choices_at(port)
	for goods: int in _buttons:
		_buttons[goods].visible = goods in choices
		_buttons[goods].text = "%s  ·  %s" % [GoodsNames.NAMES[goods], _describe(port, goods)]


func _choices_at(port: Port) -> Array[int]:
	var is_merchant: bool = Faction.is_merchant(_view.players[_view.player_id].faction)
	return port.offered_goods().filter(func(goods: int) -> bool:
		if goods == Goods.WOOD:
			return takes_wood(_view, _ship_ids)
		return is_merchant and Goods.is_exportable(goods)
	)


## Vrai si l'un de ces navires manque de bois pour ses baleinières.
static func takes_wood(view: PlayerView, ship_ids: Array[int]) -> bool:
	return ship_ids.any(func(id: int) -> bool:
		return view.ships.has(id) and (
			LoadingSystem.room_for(view.balance(), view.ships[id], Goods.WOOD) > 0
		)
	)


func _describe(port: Port, goods: int) -> String:
	if port.stock_of(goods) > 0:
		return "%d en stock" % port.stock_of(goods)
	if goods == Goods.WOOD and not _view.settlers_of(port.id).is_empty():
		return "attendre la prochaine"
	if _view.farm_cart_for(port, goods) != null:
		return "attendre la charrette"
	return "aucune exploitation"


func _choose(goods: int) -> void:
	hide()
	order_given.emit(LoadingSystem.load_order(_ship_ids, _port_id, goods))
