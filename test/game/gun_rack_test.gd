extends GdUnitTestSuite
## Les canons à l'écran : le menu du chantier naval et la barre d'un navire à portée.

var _simulation: Simulation
var _port: Port
var _ship: Ship
var _panel: ShipPanel
var _orders: Array[Order] = []


func before_test() -> void:
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.PIRATE, Faction.FRENCH], [Vector2(60, 0), Vector2(900, 0)], 1000,
		SeaMap.open_sea(), [Vector2.ZERO, Vector2(900, 60)]
	), TestBalance.free_wood())
	_port = _simulation._state.ports_of(1)[0]
	_port.add_building(Building.SHIPYARD, Vector2(-8, 0))
	_port.stockpile = {Goods.WOOD: 5, Goods.STONE: 5}
	_ship = _simulation._state.add_ship(1, Vector2(30, 0), 0.0, ShipClass.SMALL)
	_ship.guns.clear()
	_panel = auto_free((load("res://game/ships/ship_panel.tscn") as PackedScene).instantiate())
	add_child(_panel)
	_orders.clear()
	_panel.order_given.connect(func(order: Order) -> void: _orders.append(order))
	_panel.set_selected([_ship.id])


func test_the_bar_mounts_and_unmounts_guns_near_a_yard() -> void:
	_show()
	var rack: GunRack = _panel.get_node("%GunRack")
	assert_bool(rack.visible).is_false()
	assert_str(_text()).contains("Sans canon, 5 au plus")
	_port.gun_store = {GunType.SWIVEL_GUN: 2, GunType.SAKER: 5}
	_show()
	assert_bool(rack.visible).is_true()
	var row: GunRack.Row = rack.get_child(0)
	assert_str(row.title.text).is_equal("Pierrier")
	assert_bool(row.unmount.disabled).is_true()
	row.mount.pressed.emit()
	assert_str(_simulation.submit(1, _orders.pop_back() as Order)).is_empty()
	_show()
	assert_str(row.aboard.text).is_equal("1")
	assert_str(row.stored.text).is_equal("au port : 1")
	assert_str(_text()).contains("1/5 canons")
	row.unmount.pressed.emit()
	assert_str(_simulation.submit(1, _orders.pop_back() as Order)).is_empty()
	assert_dict(_ship.guns).is_empty()
	_ship.position = Vector2(400, 0)
	_show()
	assert_bool(rack.visible).is_false()


func test_the_yard_offers_the_two_guns_of_its_side() -> void:
	var view: PlayerView = _simulation.view_for(1)
	var action: BarAction = BuildingActions.forge(view, _port, GunType.SWIVEL_GUN)
	assert_str(action.refusal).is_empty()
	assert_str(action.description()).contains("Pierrier").contains("trouble l'équipage")
	assert_str(_simulation.submit(1, action.order)).is_empty()
	assert_str(BuildingActions.describe_guns(view.balance(), _port)).contains("5 × Pierrier dans")
	_port.stockpile.clear()
	action = BuildingActions.forge(_simulation.view_for(1), _port, GunType.SAKER)
	assert_str(action.refusal).contains("Il manque")


func _show() -> void:
	_panel.show_view(PlayerView.from_dict(_simulation.view_for(1).to_dict()))


func _text() -> String:
	return (_panel.get_node("%Modules") as Label).text
