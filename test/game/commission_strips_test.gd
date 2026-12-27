extends GdUnitTestSuite
## Parchemins des commandes de la métropole qui attendent une réponse.

var _state: Match
var _strips: CommissionStrips


func before_test() -> void:
	_state = Match.new(Balance.new(), 1000)
	_state.add_player(1, Faction.SPANISH)
	for index: int in 2:
		var port: Port = _state.add_port(1, Vector2(300 * index, 0))
		port.port_name = ["Port-Louis", "Port-Margot"][index]
	_strips = auto_free(preload("res://game/commissions/commission_strips.tscn").instantiate())
	add_child(_strips)


func test_each_colony_waiting_for_an_answer_is_named() -> void:
	_show()
	assert_int(_strips.get_child_count()).is_equal(0)
	for port: Port in _state.ports_of(1):
		_offer(port)
	_show()
	assert_int(_strips.get_child_count()).is_equal(2)
	assert_str(_strip(1).text).contains("Port-Margot").contains("3 fourrures contre 4 or")
	var chosen: Array[int] = []
	_strips.colony_chosen.connect(func(port: Port) -> void: chosen.append(port.id))
	_strip(1).pressed.emit()
	assert_array(chosen).is_equal([_state.ports_of(1)[1].id])


func test_an_answered_commission_leaves_the_screen() -> void:
	var port: Port = _state.ports_of(1)[0]
	_offer(port)
	_show()
	port.commission.ship_id = 12
	_show()
	await await_idle_frame()
	assert_int(_strips.get_child_count()).is_equal(0)


func _offer(port: Port) -> void:
	port.commission = Commission.new()
	port.commission.goods = Goods.FURS
	port.commission.count = 3
	port.commission.gold = 4


func _show() -> void:
	_strips.show_view(PlayerView.capture(_state, 1))


func _strip(index: int) -> Button:
	return _strips.get_child(index)
