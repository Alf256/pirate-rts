extends GdUnitTestSuite
## Fenêtre qui nomme une colonie, au début de la partie puis à chaque fondation.

const PLAYER_ID: int = 1

var _simulation: Simulation
var _state: Match
var _window: ColonyNaming
var _name: LineEdit
var _orders: Array[Order] = []


func before_test() -> void:
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH], [Vector2(20, 0)], 2000, SeaMap.open_sea(), [Vector2.ZERO]
	))
	_simulation.advance(0.1)
	_state = _simulation._state
	_orders = []
	_window = auto_free(
		(load("res://game/ports/colony_naming.tscn") as PackedScene).instantiate()
	)
	add_child(_window)
	_name = _window.get_node("%Name")
	_window.order_given.connect(func(order: Order) -> void: _orders.append(order))


func test_it_opens_once_at_the_start_with_a_proposed_name() -> void:
	_show()
	assert_bool(_window.visible).is_true()
	assert_str(_name.text).is_equal(_port().port_name)
	_press("%Close")
	_show()
	assert_bool(_window.visible).is_false()
	assert_array(_orders).is_empty()


func test_the_written_name_reaches_the_colony() -> void:
	_show()
	_name.text = "  "
	_press("%Submit")
	assert_bool(_window.visible).is_true()
	_name.text = "Belle-Rive"
	_show()
	_press("%Submit")
	assert_bool(_window.visible).is_false()
	assert_str(_simulation.submit(PLAYER_ID, _orders[0])).is_empty()
	assert_str(_port().port_name).is_equal("Belle-Rive")


func test_each_draw_gives_another_name_of_its_faction() -> void:
	_show()
	for _draw: int in 10:
		var before: String = _name.text
		_press("%Random")
		assert_str(_name.text).is_not_equal(before)
		assert_array(PortNames.BY_FACTION[Faction.FRENCH]).contains([_name.text])


func test_it_waits_for_the_screen_in_front() -> void:
	_window.is_waiting = func() -> bool: return true
	_show()
	assert_bool(_window.visible).is_false()
	_window.is_waiting = func() -> bool: return false
	_show()
	assert_bool(_window.visible).is_true()


func test_it_returns_for_a_founded_colony_but_not_a_taken_one() -> void:
	_window.is_proposed = true
	var taken: Port = _state.add_port(PLAYER_ID, Vector2(300, 0))
	_show()
	assert_bool(_window.visible).is_false()
	var founded: Port = _state.add_port(PLAYER_ID, Vector2(0, 300))
	_window.show_event(MatchEvent.create(FoundingSystem.FOUNDED, {
		"position": founded.position, "points": 50, "port_name": founded.port_name,
	}))
	_show()
	assert_bool(_window.visible).is_true()
	assert_str(_name.text).is_equal(founded.port_name)
	assert_str(_name.text).is_not_equal(taken.port_name)
	assert_bool(_name.has_focus()).is_false()
	_name.text = "Port-Neuf"
	_press("%Submit")
	assert_int(_orders[0].target_id).is_equal(founded.id)
	_show()
	assert_bool(_window.visible).is_false()


func _show() -> void:
	_window.show_view(_simulation.view_for(PLAYER_ID))


func _port() -> Port:
	return _state.ports_of(PLAYER_ID)[0]


func _press(path: String) -> void:
	(_window.get_node(path) as Button).pressed.emit()
