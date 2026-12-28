extends GdUnitTestSuite
## Bâtir une exploitation : la choisir dans le menu du port, puis montrer le gisement.

const PLAYER_ID: int = 1
const PORT_PLACE: Vector2 = Vector2.ZERO
const FIELD: Vector2 = Vector2(30, -18)
const QUARRY: Vector2 = Vector2(-28, -20)
## Le même gisement qu'un champ, mais trop loin du port.
const FAR_FIELD: Vector2 = Vector2(150, 0)

var _map: SeaMap
var _state: Match
var _client: RecordingClient
var _scene: MatchScene
var _camera: MatchCamera
var _bar: ControlBar
var _actions: PortActions
var _port: Port


class RecordingClient:
	extends MatchClient
	var orders: Array[Order] = []

	func send_order(order: Order) -> void:
		orders.append(order)


func before_test() -> void:
	_map = SeaMap.open_sea()
	_map.deposits = [
		Deposit.create(Goods.FOOD, FIELD), Deposit.create(Goods.STONE, QUARRY),
		Deposit.create(Goods.FOOD, FAR_FIELD),
	]
	_state = Match.new(Balance.new(), 1000, _map)
	_state.add_player(PLAYER_ID, Faction.FRENCH).skills.assign([&"royal_arsenal", &"fur_house"])
	_port = _state.add_port(PLAYER_ID, PORT_PLACE)
	_port.stockpile = {Goods.WOOD: 9}
	_client = auto_free(RecordingClient.new())
	_scene = TestMatchScene.create()
	_scene.setup(_client, _map)
	add_child(auto_free(_scene))
	_show()
	await await_idle_frame()
	_camera = _scene.get_node("MatchCamera")
	_camera.look_at_map(PORT_PLACE)
	_bar = _scene.get_node("Interface/ControlBar")
	_actions = _bar.get_node("%PortMenu/%PortActions")
	(_bar.get_node("%PortMenu") as PortMenu).select(_port.id)


func test_the_menu_offers_the_five_and_says_why_one_is_not_possible() -> void:
	for goods: int in Deposit.EXPLOITATIONS:
		var button: ActionButton = _button(goods)
		assert_object(button).is_not_null()
		assert_str(button.tooltip_text).contains(Deposit.title(goods, Faction.FRENCH))
		var is_near: bool = goods in [Goods.FOOD, Goods.STONE]
		assert_bool(button.disabled).is_equal(not is_near)
		assert_str(button.tooltip_text).contains("Prix" if is_near else "Aucun gisement")
	_port.stockpile.clear()
	_show()
	assert_str(_button(Goods.FOOD).tooltip_text).contains("Il manque 2 bois")


func test_a_built_one_is_improved_and_a_worksite_is_not_offered_again() -> void:
	_port.opened.append(Goods.FOOD)
	TestMaps.start_works(
		_state, _port, Worksite.Kind.EXPLOITATION, QUARRY
	).goods = Goods.STONE
	_show()
	assert_str(_button(Goods.FOOD).tooltip_text).contains(PortActions.IMPROVE_EXPLOITATION)
	assert_str(_button(Goods.STONE).tooltip_text).contains(PortActions.UNDER_WAY)


func test_only_the_possible_deposit_lights_up_and_a_click_on_it_builds() -> void:
	_button(Goods.FOOD).pressed.emit()
	assert_array(_client.orders).is_empty()
	assert_array(_lit()).contains_exactly([FIELD])
	assert_array(_ringed()).contains_exactly([FIELD])
	assert_bool((_bar.get_node("%PortMenu") as PortMenu).visible).is_false()
	_click(QUARRY, MOUSE_BUTTON_LEFT)
	assert_array(_client.orders).is_empty()
	assert_array(_lit()).contains_exactly([FIELD])
	_click(FIELD, MOUSE_BUTTON_LEFT)
	assert_array(_client.orders).has_size(1)
	assert_str(_client.orders[0].type).is_equal(OpeningSystem.OPEN)
	assert_int(_client.orders[0].goods).is_equal(Goods.FOOD)
	assert_int(_client.orders[0].target_id).is_equal(_port.id)
	assert_array(_lit()).is_empty()
	# Le port reste sélectionné : ses gisements retrouvent leur cercle.
	assert_array(_ringed()).contains_exactly_in_any_order([FIELD, QUARRY])
	assert_bool((_bar.get_node("%PortMenu") as PortMenu).visible).is_true()


func test_the_wheel_turns_the_house_before_building() -> void:
	_button(Goods.FOOD).pressed.emit()
	var house: FarmhouseNode = null
	for node: DepositNode in _scene.find_children("*", "DepositNode", true, false):
		if node.choice_house() != null:
			house = node.choice_house()
	var before: float = house.rotation.y
	_click(FIELD, MOUSE_BUTTON_WHEEL_UP)
	assert_float(angle_difference(before, house.rotation.y)).is_equal_approx(PI / 2.0, 0.01)
	_click(FIELD, MOUSE_BUTTON_LEFT)
	assert_str(_client.orders[0].text).is_equal("1")


func test_a_right_click_gives_up_without_spending() -> void:
	_button(Goods.STONE).pressed.emit()
	assert_array(_lit()).contains_exactly([QUARRY])
	_click(QUARRY, MOUSE_BUTTON_RIGHT)
	assert_array(_lit()).is_empty()
	assert_array(_client.orders).is_empty()


func test_the_camera_goes_to_a_deposit_out_of_the_screen() -> void:
	_camera.look_at_map(Vector2(400, 400))
	_button(Goods.STONE).pressed.emit()
	var place: Vector2 = _camera.unproject_position(MapSpace.to_scene(QUARRY))
	assert_bool(get_viewport().get_visible_rect().has_point(place)).is_true()


## Le chantier vient d'être lancé d'une autre façon.
func test_the_choice_ends_when_it_makes_no_sense_any_more() -> void:
	_button(Goods.FOOD).pressed.emit()
	_port.opened.append(Goods.FOOD)
	_show()
	assert_array(_lit()).is_empty()


func test_each_group_fits_on_the_wheel() -> void:
	for level: int in 3:
		for building: int in Building.of_faction(Faction.FRENCH):
			if level > 0 and building not in _port.buildings:
				_port.add_building(building, Vector2.ZERO)
		_show()
		for group: int in PortActions.Group.values():
			_actions.show_group(group)
			await await_idle_frame()
			var shown: Array[Node] = _actions.get_node("%Actions").get_children().filter(
				func(button: ActionButton) -> bool: return button.visible
			)
			for first: ActionButton in shown:
				for second: ActionButton in shown:
					assert_bool(
						first != second
						and first.get_global_rect().grow(-1.0).intersects(second.get_global_rect())
					).is_false()


func _button(goods: int) -> ActionButton:
	return _actions.button_for(PortActions.OPENINGS[goods])


func _lit() -> Array:
	return _map.deposits.filter(
		func(deposit: Deposit) -> bool: return _node_of(deposit).is_choice()
	).map(func(deposit: Deposit) -> Vector2: return deposit.position)


func _ringed() -> Array:
	return _map.deposits.filter(func(deposit: Deposit) -> bool:
		return (_node_of(deposit).get_node("Ring") as Node3D).visible
	).map(func(deposit: Deposit) -> Vector2: return deposit.position)


func _node_of(deposit: Deposit) -> DepositNode:
	return (_scene.get_node("DepositDisplay") as DepositDisplay).node_for(deposit)


func _show() -> void:
	_client.view_received.emit(PlayerView.capture(_state, PLAYER_ID))


func _click(place: Vector2, button: MouseButton) -> void:
	for is_pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = is_pressed
		event.position = _camera.unproject_position(MapSpace.to_scene(place))
		event.global_position = event.position
		get_viewport().push_input(event, true)
