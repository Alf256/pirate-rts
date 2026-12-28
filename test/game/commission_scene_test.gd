extends GdUnitTestSuite
## Commande de la métropole dans le menu du port, et navire marchand sur la mer.

const PLACE: Vector2 = Vector2(15, 0)

var _state: Match
var _port: Port
var _menu: PortMenu
var _panel: CommissionPanel


func before_test() -> void:
	_state = Match.new(Balance.new(), 1000)
	_state.add_player(1, Faction.SPANISH)
	_port = _state.add_port(1, Vector2.ZERO)
	_menu = auto_free(preload("res://game/ports/port_menu.tscn").instantiate())
	add_child(_menu)
	_show()
	_menu.select(_port.id)
	_panel = _menu.get_node("%CommissionPanel")


func test_the_panel_only_shows_with_a_trading_post() -> void:
	assert_bool(_panel.visible).is_false()
	_port.add_building(Building.TRADING_POST, PLACE)
	_port.commission_wait = 42.0
	_show()
	assert_bool(_panel.visible).is_true()
	assert_str(_text("Status")).is_equal("prochaine dans 0:42")
	assert_bool(_is_shown("Deal")).is_false()
	assert_bool(_is_shown("Answers")).is_false()


func test_the_player_reads_the_deal_and_answers() -> void:
	_offer()
	_port.stockpile = {Goods.FURS: 1}
	_show()
	assert_str(_text("Deal/Wanted")).is_equal("3")
	assert_str(_text("Deal/Gold")).is_equal("4")
	assert_object((_panel.get_node("Deal/GoodsIcon") as TextureRect).texture).is_same(
		GoodsIcon.TEXTURES[Goods.FURS]
	)
	var accept: Button = _panel.get_node("Answers/Accept")
	assert_bool(accept.disabled).is_true()
	assert_str(accept.tooltip_text).is_equal("Il manque 2 fourrures")
	_port.stockpile = {Goods.FURS: 3}
	_show()
	assert_bool(accept.disabled).is_false()
	assert_str(accept.tooltip_text).contains("3 fourrures").contains("4 or")
	var orders: Array[Order] = []
	_menu.order_given.connect(func(order: Order) -> void: orders.append(order))
	accept.pressed.emit()
	(_panel.get_node("Answers/Decline") as Button).pressed.emit()
	assert_array(orders.map(func(order: Order) -> StringName: return order.type)).is_equal(
		[TradingPostSystem.ACCEPT, TradingPostSystem.DECLINE]
	)
	assert_int(orders[0].target_id).is_equal(_port.id)


func test_a_second_commission_has_its_own_button() -> void:
	_offer()
	var other: Button = _panel.get_node("Other")
	assert_bool(other.visible).is_false()
	_port.other_commission = Commission.new()
	_port.other_commission.goods = Goods.WOOD
	_port.other_commission.count = 2
	_port.other_commission.gold = 3
	_port.stockpile = {Goods.WOOD: 2}
	_show()
	assert_bool(other.visible).is_true()
	assert_bool(other.disabled).is_false()
	assert_str(other.text).is_equal("Plutôt 2 bois contre 3 or")
	var orders: Array[Order] = []
	_menu.order_given.connect(func(order: Order) -> void: orders.append(order))
	other.pressed.emit()
	assert_int(orders[0].goods).is_equal(Goods.WOOD)


func test_once_accepted_there_is_nothing_left_to_answer() -> void:
	_offer()
	_port.commission.ship_id = 99
	_show()
	assert_bool(_is_shown("Answers")).is_false()
	assert_bool(_is_shown("Deal")).is_true()
	assert_str(_text("Status")).contains("en route")


func test_the_merchant_ship_has_its_own_label_and_cannot_be_selected() -> void:
	var fleet: FleetDisplay = auto_free(FleetDisplay.new())
	add_child(fleet)
	var ship: Ship = _state.add_ship(1, Vector2(40, 0), 0.0, ShipClass.GALLEON)
	ship.is_trader = true
	fleet.show_view(PlayerView.capture(_state, 1))
	var node: ShipNode = fleet.node_for(ship.id)
	assert_str((node.get_node("RescueLabel") as Label3D).text).is_equal("Navire marchand")
	assert_bool((node.get_node("RescueLabel") as Label3D).visible).is_true()
	assert_bool((node.get_node("LevelLabel") as Label3D).visible).is_false()
	assert_array(PlayerView.capture(_state, 1).own_ships()).is_empty()


func _offer() -> void:
	_port.add_building(Building.TRADING_POST, PLACE)
	_port.commission = Commission.new()
	_port.commission.goods = Goods.FURS
	_port.commission.count = 3
	_port.commission.gold = 4


func _show() -> void:
	_menu.show_view(PlayerView.capture(_state, 1))


func _text(path: String) -> String:
	return (_panel.get_node(path) as Label).text


func _is_shown(path: String) -> bool:
	return (_panel.get_node(path) as Control).visible
