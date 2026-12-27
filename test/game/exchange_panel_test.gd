extends GdUnitTestSuite
## Interface d'échange, à partir de la vue du joueur.

const PLAYER_ID: int = 1

var _simulation: Simulation
var _state: Match
var _port: Port
var _ship: Ship
var _panel: ExchangePanel
var _orders: Array[Order] = []


func before_test() -> void:
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH], [Vector2(12, 0)], 2000,
		TestMaps.open_sea_with([Goods.GOLD], [Vector2.ZERO]), [Vector2.ZERO]
	), TestBalance.endless_day())
	_simulation.advance(0.1)
	_state = _simulation._state
	_port = _state.ports_of(PLAYER_ID)[0]
	_ship = _state.ships[1]
	_orders = []
	_panel = auto_free(
		(load("res://game/exchange/exchange_panel.tscn") as PackedScene).instantiate()
	)
	add_child(_panel)
	_panel.order_given.connect(func(order: Order) -> void: _orders.append(order))
	_simulation.submit(PLAYER_ID, ExchangeSystem.dock_order([_ship.id], _port.id))
	_panel.open([_ship.id], _port.id)
	_show()


func test_the_hold_shows_one_tile_per_place() -> void:
	_ship.ship_class = ShipClass.WHALER
	_ship.hold = [Goods.WOOD, Goods.WHALE_OIL, Goods.WOOD]
	_show()
	var tiles: Array[GoodsTile] = _panel.hold_tiles()
	assert_int(tiles.size()).is_equal(4)
	assert_array(tiles.map(func(tile: GoodsTile) -> int: return tile.goods)).is_equal(
		[Goods.WOOD, Goods.WHALE_OIL, Goods.NONE, Goods.NONE]
	)
	assert_str(tiles[0].count_text()).is_equal("2/4")
	tiles[1].pressed.emit()
	assert_str(_orders[0].type).is_equal(ExchangeSystem.DROP)
	assert_int(_orders[0].goods).is_equal(Goods.WHALE_OIL)


func test_goods_out_of_stock_can_be_waited_for() -> void:
	_port.stockpile[Goods.GOLD] = 0
	_show()
	var tile: GoodsTile = _panel.stock_tile(Goods.GOLD)
	assert_bool(tile.disabled).is_false()
	assert_str(tile.tooltip_text).contains("Attendre")
	tile.pressed.emit()
	assert_str(_orders[0].type).is_equal(LoadingSystem.LOAD)


func test_it_closes_when_the_ship_leaves_sinks_or_on_demand() -> void:
	assert_bool(_panel.visible).is_true()
	_panel.close()
	assert_bool(_panel.visible).is_false()
	_panel.open([_ship.id], _port.id)
	assert_bool(_panel.visible).is_true()
	_simulation.submit(PLAYER_ID, MovementSystem.move_order([_ship.id], Vector2(90, 0)))
	_show()
	assert_bool(_panel.visible).is_false()
	_simulation.submit(PLAYER_ID, ExchangeSystem.dock_order([_ship.id], _port.id))
	_show()
	assert_bool(_panel.visible).is_true()
	_state.ships.erase(_ship.id)
	_show()
	assert_bool(_panel.visible).is_false()


func test_each_docked_ship_has_its_button() -> void:
	var second: Ship = _state.add_ship(PLAYER_ID, Vector2(0, 14))
	second.exchange_port_id = _port.id
	_panel.open([_ship.id, second.id], _port.id)
	_show()
	var ships: HBoxContainer = _panel.get_node("%Ships")
	assert_bool(ships.visible).is_true()
	(ships.get_child(1) as Button).pressed.emit()
	assert_str((_panel.get_node("%ShipName") as Label).text).is_equal(second.ship_name)


func test_the_cursor_changes_only_over_its_own_ports() -> void:
	var camera: Camera3D = auto_free(Camera3D.new())
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.look_at_from_position(Vector3(0.0, 100.0, 0.0), Vector3.ZERO, Vector3.FORWARD)
	camera.make_current()
	var input: OrderInput = auto_free(
		(load("res://game/orders/order_input.tscn") as PackedScene).instantiate()
	)
	add_child(input)
	_panel.close()
	_port.position = MapSpace.under_pointer(camera, get_viewport().get_mouse_position()) as Vector2
	input.show_view(_simulation.view_for(PLAYER_ID))
	input._process(0.0)
	assert_bool(input.is_exchange_shown).is_false()
	input.set_selected([_ship.id])
	input._process(0.0)
	assert_bool(input.is_exchange_shown).is_true()
	_port.owner_id = PLAYER_ID + 1
	input.show_view(_simulation.view_for(PLAYER_ID))
	input._process(0.0)
	assert_bool(input.is_exchange_shown).is_false()


func _show() -> void:
	_panel.show_view(_simulation.view_for(PLAYER_ID))
