extends GdUnitTestSuite
## Menu en cercle d'un port, dans la scène de partie, à la souris.

const PLAYER_ID: int = 1
const PORT_PLACE: Vector2 = Vector2(40, 0)
const SMALLEST_ZOOM: float = 30.0
const LARGEST_ZOOM: float = 200.0

var _state: Match
var _client: MatchClient
var _scene: MatchScene
var _camera: MatchCamera
var _bar: ControlBar
var _menu: PortMenu
var _port_id: int


func before_test() -> void:
	_state = Match.new(Balance.new(), 1000)
	_state.add_player(PLAYER_ID, Faction.FRENCH).skills.assign([&"royal_arsenal", &"fur_house"])
	_state.add_ship(PLAYER_ID, Vector2.ZERO)
	_port_id = _state.add_port(PLAYER_ID, PORT_PLACE).id
	_client = auto_free(MatchClient.new())
	_scene = TestMatchScene.create()
	_scene.setup(_client, SeaMap.open_sea())
	add_child(auto_free(_scene))
	_show()
	await await_idle_frame()
	_camera = _scene.get_node("MatchCamera")
	_bar = _scene.get_node("Interface/ControlBar")
	_menu = _bar.get_node("%PortMenu")


func test_a_click_on_the_port_opens_the_menu_and_a_click_elsewhere_closes_it() -> void:
	assert_bool(_menu.visible).is_false()
	_camera.look_at_map(PORT_PLACE)
	_click(PORT_PLACE)
	assert_bool(_menu.visible).is_true()
	await await_idle_frame()
	var port: Vector2 = _camera.unproject_position(MapSpace.to_scene(PORT_PLACE))
	assert_float(_menu.wheel_rect().get_center().distance_to(port)).is_less(60.0)
	# Entre deux boutons, le clic reste dans le menu.
	var centers: Array = _menu.get_node("%PortActions/%Actions").get_children().map(
		func(button: ActionButton) -> Vector2: return button.get_global_rect().get_center()
	)
	_push(centers[0].lerp(centers[1], 0.5))
	assert_bool(_menu.visible).is_true()
	_push(_menu.wheel_rect().position + Vector2.ONE * 4.0)
	assert_bool(_menu.visible).is_false()


func test_escape_closes_the_menu() -> void:
	_click(PORT_PLACE)
	var key := InputEventKey.new()
	key.keycode = KEY_ESCAPE
	key.pressed = true
	get_viewport().push_input(key, true)
	assert_bool(_menu.visible).is_false()


func test_the_menu_stays_whole_on_the_screen_at_every_zoom() -> void:
	for index: int in 4:
		TestMaps.start_works(
			_state, _state.ports[_port_id], Worksite.Kind.BUILDING,
			PORT_PLACE + Vector2(20 * index, 20), Building.TOWER
		)
	_show()
	_click(PORT_PLACE)
	var top: float = (_scene.get_node("Interface/ScorePanel") as ScorePanel).bar_height()
	var screen: Rect2 = _scene.get_viewport().get_visible_rect()
	var free := Rect2(0.0, top, screen.size.x, screen.size.y - top)
	for zoom: float in [SMALLEST_ZOOM, LARGEST_ZOOM]:
		_camera.size = zoom
		for way: Vector2 in [Vector2.ZERO, Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			_camera.look_at_map(PORT_PLACE + way * zoom)
			await await_idle_frame()
			await await_idle_frame()
			assert_bool(free.encloses(_menu.wheel_rect())).is_true()
			assert_bool(free.encloses(_menu.side_rect())).is_true()
			assert_bool(_menu.wheel_rect().intersects(_menu.side_rect())).is_false()
	for button: ActionButton in _menu.get_node("%PortActions/%Actions").get_children():
		if button.visible:
			assert_bool(_menu.wheel_rect().encloses(button.get_global_rect())).is_true()


func test_the_menu_shows_the_stock_the_buildings_their_price_and_what_is_missing() -> void:
	_state.ports[_port_id].stockpile = {Goods.WOOD: 1}
	_show()
	_click(PORT_PLACE)
	var stock: GoodsCounts = _menu.get_node("%PortPanel/%Stock")
	assert_str(stock.text_for(Goods.WOOD)).is_equal("1/3")
	var actions: PortActions = _menu.get_node("%PortActions")
	for building: int in Building.of_faction(Faction.FRENCH):
		var button: ActionButton = actions.button_for(BuildingSystem.ORDERS[building])
		assert_str(button.tooltip_text).contains("Prix").contains("Il manque")
	assert_object(actions.button_for(PortActions.SHIP)).is_not_null()
	assert_object(actions.button_for(PortActions.UPGRADE_PORT)).is_not_null()


func test_the_menu_steps_aside_while_a_building_is_placed() -> void:
	_click(PORT_PLACE)
	_bar.set_placing(true)
	assert_bool(_menu.visible).is_false()
	_bar.set_placing(false)
	assert_bool(_menu.visible).is_true()


func test_the_signs_of_the_port_hide_behind_its_open_menu() -> void:
	var signs: Node3D = (_scene.get_node("PortDisplay") as PortDisplay).node_for(_port_id).get_node("Signs")
	_click(PORT_PLACE)
	assert_bool(signs.visible).is_false()
	_bar.set_selected([_state.ships.keys()[0]] as Array[int])
	assert_bool(signs.visible).is_true()


func test_the_top_bar_counts_the_eleven_goods_on_one_line() -> void:
	_state.ports[_port_id].stockpile = {Goods.RUM: 2, Goods.GUNPOWDER: 1}
	_show()
	await await_idle_frame()
	var totals: GoodsCounts = _scene.get_node("Interface/ScorePanel/%Totals")
	var heights: Dictionary[float, bool] = {}
	for item: Control in totals.get_children():
		assert_bool(item.visible).is_true()
		heights[item.position.y] = true
	assert_int(totals.get_child_count()).is_equal(11)
	assert_int(heights.size()).is_equal(1)
	assert_str(totals.text_for(Goods.RUM)).is_equal("2")
	var bar: Control = _scene.get_node("Interface/ScorePanel")
	assert_float(bar.get_combined_minimum_size().x).is_less_equal(1280.0)


func test_the_top_bar_stays_thin_with_a_full_stock_and_high_scores() -> void:
	for goods: int in Goods.ALL:
		_state.ports[_port_id].stockpile[goods] = Balance.TRIAL_MAX_STOCKPILE
	for player: Player in _state.players.values():
		player.score = 1999
	_show()
	await await_idle_frame()
	var panel: ScorePanel = _scene.get_node("Interface/ScorePanel")
	assert_float(panel.bar_height()).is_less_equal(32.0)
	assert_float(panel.get_combined_minimum_size().x).is_less_equal(1280.0)


func test_works_on_credit_say_what_is_left_to_pay() -> void:
	var player: Player = _state.players[PLAYER_ID]
	var port: Port = _state.ports[_port_id]
	port.stockpile = {Goods.WOOD: 3}
	var view: PlayerView = PlayerView.capture(_state, PLAYER_ID)
	var cost: Dictionary[int, int] = {Goods.WOOD: 3, Goods.STONE: 2}
	var action := BarAction.new()
	action.ask_works_price(cost, view, port)
	assert_str(action.refusal).is_not_empty()
	player.skills.append(&"credit")
	view = PlayerView.capture(_state, PLAYER_ID)
	action.ask_works_price(cost, view, port)
	assert_str(action.refusal).is_empty()
	assert_str(action.description()).contains("À crédit : 2 pierres à payer")



func _show() -> void:
	_client.view_received.emit(PlayerView.capture(_state, PLAYER_ID))


func _click(point: Vector2) -> void:
	_push(_camera.unproject_position(MapSpace.to_scene(point)))


func _push(at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = at
		get_viewport().push_input(click, true)
