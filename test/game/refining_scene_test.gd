extends GdUnitTestSuite
## Lignes de raffinage du port sélectionné.

var _state: Match
var _port: Port
var _menu: PortMenu


func before_test() -> void:
	_state = Match.new(Balance.new(), 1000)
	_state.add_player(1, Faction.FRENCH)
	_port = _state.add_port(1, Vector2.ZERO)
	_menu = auto_free(preload("res://game/ports/port_menu.tscn").instantiate())
	add_child(_menu)
	_show()
	_menu.select(_port.id)


func test_the_player_reads_what_is_made_and_what_is_missing() -> void:
	assert_int(_rows().size()).is_equal(0)
	_port.add_building(Building.DISTILLERY, Vector2(15, 0))
	_port.stockpile = {Goods.FOOD: 1}
	_show()
	assert_str(_status(0)).is_equal("manque 1 nourriture")
	assert_str(_rows()[0].tooltip_text).contains("Rhum : 2 nourriture").contains("1:00")
	_port.stockpile = {Goods.FOOD: 2}
	_port.refining = {Goods.RUM: 42.0}
	_show()
	assert_str(_status(0)).is_equal("dans 0:42")
	_port.stockpile = {Goods.FOOD: 2, Goods.RUM: 3}
	_show()
	assert_str(_status(0)).is_equal("stock plein")
	_port.add_building(Building.POWDER_MILL, Vector2(0, 15))
	_show()
	assert_int(_rows().size()).is_equal(2)
	assert_str(_status(1)).contains("bois").contains("pierre")


func test_a_click_stops_the_work_and_another_resumes_it() -> void:
	_port.add_building(Building.DISTILLERY, Vector2(15, 0))
	_show()
	var orders: Array[Order] = []
	_menu.order_given.connect(func(order: Order) -> void: orders.append(order))
	_rows()[0].pressed.emit()
	_port.paused_products = [Goods.RUM]
	_show()
	assert_str(_status(0)).is_equal("arrêté")
	_rows()[0].pressed.emit()
	assert_array(orders.map(func(order: Order) -> StringName: return order.type)).is_equal(
		[RefiningSystem.PAUSE, RefiningSystem.RESUME]
	)
	assert_int(orders[0].goods).is_equal(Goods.RUM)
	assert_int(orders[0].target_id).is_equal(_port.id)


func test_a_workshop_stopped_by_the_night_says_so() -> void:
	_port.add_building(Building.DISTILLERY, Vector2(15, 0))
	_port.stockpile = {Goods.FOOD: 2}
	_state.time = _state.balance.day_duration + _state.balance.twilight_duration
	_show()
	assert_str(_status(0)).is_equal("arrêt de nuit")
	assert_str(_rows()[0].tooltip_text).contains("pour la nuit, il reprend dans 4:00")


func _show() -> void:
	_menu.show_view(PlayerView.capture(_state, 1))


func _rows() -> Array[Node]:
	return _menu.get_node("%RefiningPanel").get_children().filter(
		func(row: RefiningRow) -> bool: return row.visible
	)


func _status(index: int) -> String:
	return (_rows()[index].get_node("Content/Status") as Label).text
