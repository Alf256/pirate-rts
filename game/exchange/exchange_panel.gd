class_name ExchangePanel
extends PanelContainer
## Échange entre un navire à quai et son port : le stock d'un côté, la cale de l'autre. Il
## s'ouvre quand un navire envoyé au port arrive, et se ferme quand il part ou coule.

signal order_given(order: Order)

const STOCK_COLUMNS: int = 5
const HOLD_COLUMNS: int = 3

var _view: PlayerView
var _port_id: int = 0
## Navires envoyés à ce port par le dernier ordre, et celui dont on voit la cale.
var _ship_ids: Array[int] = []
var _ship_id: int = 0
var _stock_tiles: Dictionary[int, GoodsTile] = {}
var _hold_tiles: Array[GoodsTile] = []

@onready var _ships: HBoxContainer = %Ships
@onready var _stock: GridContainer = %Stock
@onready var _hold: GridContainer = %Hold
@onready var _port_name: Label = %PortName
@onready var _ship_name: Label = %ShipName
@onready var _drop_all: Button = %DropAll


func _ready() -> void:
	_stock.columns = STOCK_COLUMNS
	_hold.columns = HOLD_COLUMNS
	for goods: int in Goods.ALL:
		var tile := GoodsTile.new()
		tile.chosen.connect(_take)
		_stock.add_child(tile)
		_stock_tiles[goods] = tile
	_drop_all.pressed.connect(_drop.bind(Goods.NONE, true))
	(%Close as Button).pressed.connect(close)


func open(ship_ids: Array[int], port_id: int) -> void:
	_ship_ids = ship_ids.duplicate()
	_port_id = port_id
	_ship_id = 0
	_refresh()


func close() -> void:
	_ship_ids.clear()
	_refresh()


func show_view(view: PlayerView) -> void:
	_view = view
	if not _ship_ids.is_empty():
		_refresh()


func stock_tile(goods: int) -> GoodsTile:
	return _stock_tiles[goods]


## Une par place de cale, pleine ou vide.
func hold_tiles() -> Array[GoodsTile]:
	return _hold_tiles.filter(func(tile: GoodsTile) -> bool: return tile.visible)


func _refresh() -> void:
	var port: Port = _view.ports.get(_port_id) if _view != null else null
	var docked: Array[int] = []
	if port != null and port.owner_id == _view.player_id:
		docked = _ship_ids.filter(func(id: int) -> bool:
			return _view.ships.has(id) and (
				ExchangeSystem.is_docked(_view.balance(), _view.ships[id], port)
			)
		)
	visible = not docked.is_empty()
	if not visible:
		return
	if _ship_id not in docked:
		_ship_id = docked[0]
	_show_ships(docked)
	_show_stock(port, _view.ships[_ship_id])
	_show_hold(port, _view.ships[_ship_id])


## Un bouton par navire à quai, s'il y en a plusieurs.
func _show_ships(docked: Array[int]) -> void:
	_ships.visible = docked.size() > 1
	for index: int in maxi(docked.size(), _ships.get_child_count()):
		if index >= _ships.get_child_count():
			var added := Button.new()
			added.focus_mode = Control.FOCUS_NONE
			added.theme_type_variation = &"SmallButton"
			added.toggle_mode = true
			added.pressed.connect(func() -> void: _select(added.get_meta(&"ship_id") as int))
			_ships.add_child(added)
		var button := _ships.get_child(index) as Button
		button.visible = index < docked.size()
		if button.visible:
			button.set_meta(&"ship_id", docked[index])
			button.text = _view.ships[docked[index]].ship_name
			button.set_pressed_no_signal(docked[index] == _ship_id)


func _select(ship_id: int) -> void:
	_ship_id = ship_id
	_refresh()


## Une ressource épuisée que le port produit s'attend à quai, par l'ordre de chargement.
func _show_stock(port: Port, ship: Ship) -> void:
	_port_name.text = port.port_name
	var limit: int = port.stockpile_limit(_view.balance())
	var offered: Array[int] = port.offered_goods()
	for goods: int in _stock_tiles:
		var tooltip: String = "%s : %d sur %d" % [
			GoodsNames.NAMES[goods], port.stock_of(goods), limit
		]
		var refusal: String = ExchangeSystem.take_refusal(
			_view.balance(), ship, port, _view.own_ports(), goods
		)
		if _is_awaited(port, ship, goods, offered):
			refusal = ""
			tooltip += "\nAttendre la prochaine à quai"
		_stock_tiles[goods].show_goods(goods, str(port.stock_of(goods)), tooltip, refusal)


func _is_awaited(port: Port, ship: Ship, goods: int, offered: Array[int]) -> bool:
	return port.stock_of(goods) == 0 and goods in offered and (
		LoadingSystem.room_for(_view.balance(), ship, goods) > 0
	)


func _show_hold(port: Port, ship: Ship) -> void:
	var balance: Balance = _view.balance()
	_ship_name.text = ship.ship_name
	var places: Array[Vector2i] = []
	for goods: int in Goods.ALL:
		var left: int = ship.hold.count(goods)
		while left > 0:
			places.append(Vector2i(goods, mini(left, balance.units_per_hold(goods))))
			left -= places[-1].y
	while places.size() < balance.holds_of(ship):
		places.append(Vector2i(Goods.NONE, 0))
	while _hold_tiles.size() < places.size():
		var tile := GoodsTile.new()
		tile.chosen.connect(_drop)
		_hold.add_child(tile)
		_hold_tiles.append(tile)
	for index: int in _hold_tiles.size():
		_hold_tiles[index].visible = index < places.size()
		if index < places.size():
			_show_place(_hold_tiles[index], places[index], port, ship)
	_drop_all.disabled = not ship.has_cargo


func _show_place(tile: GoodsTile, place: Vector2i, port: Port, ship: Ship) -> void:
	if place.x == Goods.NONE:
		tile.show_goods(Goods.NONE, "", "Place vide", "")
		return
	var per_hold: int = _view.balance().units_per_hold(place.x)
	var count: String = "%d/%d" % [place.y, per_hold] if per_hold > 1 else ""
	var tooltip: String = GoodsNames.NAMES[place.x]
	if ExchangeSystem.is_smuggled(_view.balance(), port, place.x):
		tooltip += "\nVendue en contrebande : %d points" % _view.balance().smuggled_oil_points
	tile.show_goods(
		place.x, count, tooltip,
		ExchangeSystem.drop_refusal(_view.balance(), ship, port, place.x)
	)


func _take(goods: int, is_all: bool) -> void:
	if (_view.ports[_port_id] as Port).stock_of(goods) == 0:
		order_given.emit(LoadingSystem.load_order([_ship_id], _port_id, goods))
	else:
		order_given.emit(ExchangeSystem.take_order(_ship_id, _port_id, goods, is_all))


func _drop(goods: int, is_all: bool) -> void:
	order_given.emit(ExchangeSystem.drop_order(_ship_id, _port_id, goods, is_all))
