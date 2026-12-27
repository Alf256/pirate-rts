extends GdUnitTestSuite
## Les munitions à l'écran : la ligne près d'un chantier naval et le choix des boulets.

var _simulation: Simulation
var _port: Port
var _ship: Ship
var _orders: Array[Order] = []


func before_test() -> void:
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(60, 0), Vector2(900, 0)], 1000,
		SeaMap.open_sea(), [Vector2.ZERO, Vector2(900, 60)]
	), TestBalance.free_wood())
	_port = _simulation._state.ports_of(1)[0]
	_port.add_building(Building.SHIPYARD, Vector2(-8, 0))
	_port.stockpile = {Goods.WOOD: 5, Goods.STONE: 5}
	_ship = _simulation._state.add_ship(1, Vector2(30, 0), 0.0, ShipClass.SMALL)
	_ship.shots = {Ammo.ROUND_SHOT: 20}
	_ship.powder = 0
	_orders.clear()


func test_the_line_loads_shot_and_powder_near_a_yard() -> void:
	var rack: MagazineRack = auto_free(MagazineRack.new())
	add_child(rack)
	rack.order_given.connect(func(order: Order) -> void: _orders.append(order))
	_port.armory = {Ammo.CHAIN_SHOT: 100}
	rack.show_ship(_ship, _view())
	assert_bool(rack.visible).is_true()
	rack._rows[Ammo.CHAIN_SHOT].mount.pressed.emit()
	rack._rows[Ammo.NONE].mount.pressed.emit()
	rack._rows[Ammo.ROUND_SHOT].unmount.pressed.emit()
	for order: Order in _orders:
		assert_str(_simulation.submit(1, order)).is_empty()
	assert_dict(_ship.shots).is_equal({Ammo.CHAIN_SHOT: 50})
	assert_int(_ship.powder).is_equal(100)
	assert_str(rack._rows[Ammo.NONE].mount.tooltip_text).contains("2 bois").contains("poudrière")
	_ship.position = Vector2(500, 0)
	rack.show_ship(_ship, _view())
	assert_bool(rack.visible).is_false()


func test_a_click_chooses_the_shot_and_red_shows_what_lacks() -> void:
	var choice: AmmoChoice = auto_free(AmmoChoice.new())
	add_child(choice)
	choice.order_given.connect(func(order: Order) -> void: _orders.append(order))
	choice.set_selected([_ship.id])
	choice.show_view(_view())
	assert_bool(choice.visible).is_true()
	assert_bool(choice._buttons[Ammo.CHAIN_SHOT].disabled).is_true()
	assert_that(choice._powder.get_theme_color(&"font_color")).is_equal(AmmoChoice.EMPTY)
	_ship.shots[Ammo.CHAIN_SHOT] = 10
	_ship.powder = 40
	choice.show_view(_view())
	assert_that(choice._powder.get_theme_color(&"font_color")).is_equal(AmmoChoice.OTHER)
	choice._buttons[Ammo.CHAIN_SHOT].pressed.emit()
	assert_str(_simulation.submit(1, _orders[0])).is_empty()
	choice.show_view(_view())
	assert_str(choice._buttons[Ammo.CHAIN_SHOT].text).is_equal("10")
	assert_that(choice._buttons[Ammo.CHAIN_SHOT].get_theme_color(&"font_color")).is_equal(AmmoChoice.CHOSEN)
	_ship.guns.clear()
	choice.show_view(_view())
	assert_bool(choice.visible).is_false()


func _view() -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(1).to_dict())
