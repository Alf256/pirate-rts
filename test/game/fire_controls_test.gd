extends GdUnitTestSuite
## Réglage du tir dans la barre du bas, pour un navire ou un groupe.

const PLAYER_ID: int = 1

var _state: Match
var _controls: FireControls
var _orders: Array[Order] = []
var _ships: Array[Ship] = []


func before_test() -> void:
	_state = Match.new(Balance.new(), 1000)
	_state.add_player(PLAYER_ID, Faction.FRENCH)
	_ships = []
	_orders = []
	for index: int in 3:
		_ships.append(_state.add_ship(PLAYER_ID, Vector2(30 * index, 0)))
	_controls = auto_free(
		(load("res://game/ships/fire_controls.tscn") as PackedScene).instantiate()
	)
	add_child(_controls)
	_controls.setup(SeaMap.open_sea())
	_controls.order_given.connect(func(order: Order) -> void: _orders.append(order))


func test_nothing_shows_without_a_ship_to_command() -> void:
	_select([])
	assert_bool(_controls.visible).is_false()
	_ships[0].is_trader = true
	_select([_ships[0]])
	assert_bool(_controls.visible).is_false()


func test_the_current_setting_is_pressed() -> void:
	_ships[1].fire_stance = FireStance.HOLD
	_select([_ships[0]])
	assert_array(_pressed()).contains_exactly([FireStance.FREE])
	_select([_ships[1]])
	assert_array(_pressed()).contains_exactly([FireStance.HOLD])
	_select([_ships[0], _ships[1]])
	assert_array(_pressed()).is_empty()


func test_a_button_sets_the_whole_group_without_the_ships_nobody_commands() -> void:
	_ships[2].is_trader = true
	_select(_ships)
	(_stances()[FireStance.HOLD] as Button).pressed.emit()
	assert_int(_orders.size()).is_equal(1)
	assert_array(_orders[0].ship_ids).contains_exactly([_ships[0].id, _ships[1].id])
	assert_str(_orders[0].text).is_equal(FireStance.KEYS[FireStance.HOLD])


func test_the_fire_button_serves_only_ships_on_command() -> void:
	_select(_ships)
	assert_bool(_fire().visible).is_false()
	_ships[1].fire_stance = FireStance.ON_COMMAND
	_select(_ships)
	assert_bool(_fire().visible).is_true()
	assert_bool(_fire().disabled).is_false()
	_fire().pressed.emit()
	assert_array(_orders[0].ship_ids).contains_exactly([_ships[1].id])
	_ships[1].larboard_reload = 3.0
	_ships[1].starboard_reload = 2.0
	_select(_ships)
	assert_bool(_fire().disabled).is_true()
	assert_str(_fire().text).contains("2 s")


func _select(ships: Array[Ship]) -> void:
	var ids: Array[int] = []
	for ship: Ship in ships:
		ids.append(ship.id)
	_controls.set_selected(ids)
	_controls.show_view(PlayerView.from_dict(PlayerView.capture(_state, PLAYER_ID).to_dict()))


func _stances() -> Array[Node]:
	return _controls.get_node("%Stances").get_children()


func _fire() -> Button:
	return _controls.get_node("%Fire")


func _pressed() -> Array[int]:
	var found: Array[int] = []
	for stance: int in FireStance.ALL:
		if (_stances()[stance] as Button).button_pressed:
			found.append(stance)
	return found
