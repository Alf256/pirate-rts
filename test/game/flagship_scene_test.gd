extends GdUnitTestSuite
## Le navire amiral et son radeau, sur la carte et dans le panneau.

var _simulation: Simulation
var _ship: Ship


func before_test() -> void:
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(30, 0), Vector2(900, 0)], 1000,
		SeaMap.open_sea(), [Vector2.ZERO, Vector2(900, 60)]
	))
	_ship = _simulation._state.ships.values()[0]


func test_the_flagship_has_a_crown_and_the_raft_its_own_look() -> void:
	var fleet: FleetDisplay = auto_free(FleetDisplay.new())
	add_child(fleet)
	fleet.show_view(_simulation.view_for(1))
	var node: ShipNode = fleet.node_for(_ship.id)
	# La couronne et la barre de coque ne se montrent que sous le pointeur.
	for is_pointed: bool in [false, true]:
		fleet.point_at(_ship.id if is_pointed else 0)
		assert_bool((node.get_node("FlagshipIcon") as Node3D).visible).is_equal(is_pointed)
		assert_bool((node.get_node("HullBar") as Node3D).visible).is_equal(is_pointed)
	assert_int(node.find_children("*", "FlagshipPennant", true, false).size()).is_equal(1)
	_ship.hull = 0.0
	_simulation.advance(1.0)
	fleet.show_view(_simulation.view_for(1))
	assert_object(fleet.node_for(_ship.id)).is_same(node)
	assert_bool(node._model is RaftModel).is_true()
	assert_bool((node.get_node("HullBar") as Node3D).visible).is_false()
	assert_str(SeaHover.describe_ship(_ship, _simulation.view_for(1))).contains("Radeau")
	_ship.is_raft = false
	fleet.show_view(_simulation.view_for(1))
	assert_bool(node._model is RaftModel).is_false()
	assert_object(node._pennant).is_not_null()


func test_the_panel_offers_to_rebuild_with_the_price() -> void:
	var panel: ShipPanel = auto_free(
		(load("res://game/ships/ship_panel.tscn") as PackedScene).instantiate()
	)
	add_child(panel)
	var orders: Array[Order] = []
	panel.order_given.connect(func(order: Order) -> void: orders.append(order))
	panel.set_selected([_ship.id])
	panel.show_view(_simulation.view_for(1))
	assert_str((panel.get_node("%Level") as Label).text).contains("Frégate amirale")
	_ship.hull = 0.0
	_simulation.advance(0.1)
	var port: Port = _simulation._state.ports_of(1)[0]
	port.add_building(Building.SAWMILL, Vector2(-20, 0))
	_simulation.advance(Simulation.STEP)
	port.stockpile = {Goods.WOOD: 3}
	panel.show_view(_simulation.view_for(1))
	var button: ActionButton = panel.get_node("%Repair")
	assert_str(button.tooltip_text).contains("Prix : 3 bois, 1 pierre").contains("Il manque 1 pierre")
	port.stockpile[Goods.STONE] = 1
	panel.show_view(_simulation.view_for(1))
	assert_bool(button.disabled).is_false()
	button.pressed.emit()
	assert_int(orders.size()).is_equal(1)
	assert_str(_simulation.submit(1, orders[0])).is_empty()
	panel.show_view(_simulation.view_for(1))
	assert_bool(button.disabled).is_true()


func test_the_wreck_shows_what_is_left_to_take_back() -> void:
	_ship.modules = [ShipModule.LARGE_HOLD, ShipModule.DOUBLED_HULL]
	_ship.hull = 0.0
	_simulation.advance(0.1)
	var wrecks: WreckDisplay = auto_free(WreckDisplay.new())
	add_child(wrecks)
	wrecks.show_view(_simulation.view_for(1))
	assert_object(wrecks.node_for(1)).is_not_null()
	assert_str(wrecks._label.text).contains("2 améliorations")
	_ship.is_raft = false
	_simulation.advance(2.5)
	wrecks.show_view(_simulation.view_for(1))
	assert_str(wrecks._label.text).contains("%")
	_simulation.advance(3.0)
	wrecks.show_view(_simulation.view_for(1))
	assert_object(wrecks.node_for(1)).is_null()
