extends GdUnitTestSuite
## Le petit navire et ses quatre classes, dans le panneau et sur la carte.

var _simulation: Simulation
var _ship: Ship


func before_test() -> void:
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(60, 0), Vector2(900, 0)], 1000,
		SeaMap.open_sea(), [Vector2.ZERO, Vector2(900, 60)]
	))
	_ship = _simulation._state.add_ship(1, Vector2(30, 0), 0.0, ShipClass.SMALL)


func test_the_panel_counts_experience_then_offers_the_four_classes() -> void:
	var panel: ShipPanel = auto_free(
		(load("res://game/ships/ship_panel.tscn") as PackedScene).instantiate()
	)
	add_child(panel)
	var orders: Array[Order] = []
	panel.order_given.connect(func(order: Order) -> void: orders.append(order))
	panel.set_selected([_ship.id])
	_ship.experience = 2
	panel.show_view(_simulation.view_for(1))
	var choice: ShipClassChoice = panel.get_node("%ShipClassChoice")
	assert_bool(choice.visible).is_false()
	assert_str((panel.get_node("%Level") as Label).text).contains("Goélette")
	assert_str((panel.get_node("%Modules") as Label).text).contains("1 point d'expérience")
	_ship.experience = 3
	_simulation._state.ports_of(1)[0].stockpile = {Goods.WOOD: 3, Goods.STONE: 2, Goods.CLOTH: 1}
	panel.show_view(_simulation.view_for(1))
	assert_bool(choice.visible).is_true()
	assert_int(choice.get_child_count()).is_equal(4)
	var button: ActionButton = choice.get_child(1)
	assert_str(button.tooltip_text).contains("Galion").contains("2 cargaisons").contains("3 bois")
	button.pressed.emit()
	assert_str(_simulation.submit(1, orders[0])).is_empty()
	panel.show_view(_simulation.view_for(1))
	assert_bool(choice.visible).is_false()
	assert_str((panel.get_node("%Level") as Label).text).contains("Galion")


func test_each_class_has_its_size_and_a_big_one_its_name() -> void:
	var fleet: FleetDisplay = auto_free(FleetDisplay.new())
	add_child(fleet)
	var sizes: Array[float] = []
	for ship_class: int in [ShipClass.SMALL, ShipClass.FRIGATE, ShipClass.SHIP_OF_THE_LINE]:
		_ship.ship_class = ship_class
		fleet.show_view(_simulation.view_for(1))
		sizes.append(fleet.node_for(_ship.id)._model.scale.x)
	assert_float(sizes[0]).is_less(sizes[1])
	assert_float(sizes[1]).is_less(sizes[2])
	var label: Label3D = fleet.node_for(_ship.id).get_node("LevelLabel")
	assert_str(label.text).is_equal("Vaisseau de ligne")
