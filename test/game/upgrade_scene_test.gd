extends GdUnitTestSuite
## Boutons d'amélioration, et détails ajoutés aux modèles.

const PLACE: Vector2 = Vector2(12, 5)

var _state: Match
var _port: Port


func before_test() -> void:
	_state = Match.new(Balance.new(), 1000)
	_state.add_player(1, Faction.FRENCH)
	_port = _state.add_port(1, Vector2.ZERO)


func test_the_price_the_time_and_the_gain_are_read_before_paying() -> void:
	var actions: PortActions = _actions()
	var port_button: ActionButton = actions.button_for(PortActions.UPGRADE_PORT)
	assert_bool(port_button.disabled).is_true()
	assert_str(port_button.tooltip_text).contains("Port niv. 2").contains("1:00").contains(
		"Prix : 2 bois, 2 pierres"
	).contains("4 places").contains("Il manque")
	assert_object(actions.button_for(PortActions.UPGRADES[Building.TOWER])).is_null()

	_port.stockpile = {Goods.WOOD: 9, Goods.STONE: 9, Goods.FOOD: 9}
	_port.add_building(Building.TOWER, PLACE)
	_port.add_building(Building.SAWMILL, -PLACE)
	actions.show_view(PlayerView.capture(_state, 1))
	assert_object(actions.button_for(BuildingSystem.ORDERS[Building.TOWER])).is_null()
	# Une deuxième scierie ou une meilleure : au joueur de choisir.
	assert_object(actions.button_for(BuildingSystem.ORDERS[Building.SAWMILL])).is_not_null()
	assert_object(actions.button_for(ExploitationActions.UPGRADE)).is_not_null()

	var orders: Array[Order] = []
	actions.order_given.connect(func(order: Order) -> void: orders.append(order))
	var tower: ActionButton = actions.button_for(PortActions.UPGRADES[Building.TOWER])
	assert_str(tower.tooltip_text).contains("2 canons de plus").contains("1 canon de plus")
	tower.pressed.emit()
	assert_str(orders[0].type).is_equal(UpgradeSystem.UPGRADE_BUILDING)
	assert_vector(orders[0].target).is_equal(PLACE)

	var unit: Settlers = _state.settlers.values()[0]
	unit.is_upgrading = true
	unit.building_place = PLACE
	actions.show_view(PlayerView.capture(_state, 1))
	assert_str(tower.tooltip_text).contains("Des colons y travaillent")
	unit.is_upgrading = false
	_port.building_levels[0] = 4
	actions.show_view(PlayerView.capture(_state, 1))
	assert_str(tower.tooltip_text).contains("Tour niv. 5").contains("2:30").contains(
		"Prix : 6 bois, 5 pierres, 1 rhum, 1 toile"
	).contains("5 canons de plus").contains("4 canons de plus")
	_port.building_levels[0] = 5
	actions.show_view(PlayerView.capture(_state, 1))
	assert_str(tower.tooltip_text).contains("Niveau maximum").contains("5 canons")


func test_of_two_sawmills_the_one_nobody_works_on_is_offered() -> void:
	_port.add_building(Building.SAWMILL, PLACE)
	_port.add_building(Building.SAWMILL, -PLACE)
	var unit: Settlers = _state.settlers.values()[0]
	unit.is_upgrading = true
	unit.building_place = PLACE
	var actions: PortActions = _actions()
	var orders: Array[Order] = []
	actions.order_given.connect(func(order: Order) -> void: orders.append(order))
	actions.button_for(ExploitationActions.UPGRADE).pressed.emit()
	assert_vector(orders[0].target).is_equal(-PLACE)


func test_every_level_adds_a_detail_to_the_model() -> void:
	var display: PortDisplay = auto_free(PortDisplay.new())
	add_child(display)
	display.setup(SeaMap.open_sea(), func(_point: Vector2) -> float: return 1.0)
	# La scierie change de logis au lieu de gagner un détail (`farmhouse_scene_test`).
	var buildings: Array[int] = Building.of_faction(Faction.FRENCH).filter(
		func(building: int) -> bool: return building != Building.SAWMILL
	)
	for building: int in buildings:
		_port.add_building(building, Vector2.from_angle(building) * 14.0)
	for level: int in range(1, Balance.MAX_LEVEL + 1):
		_port.level = level
		_port.building_levels.fill(level)
		for _repeat: int in 2:
			display.show_view(PlayerView.capture(_state, 1))
		var shown: PortNode = display.node_for(_port.id)
		var models: Array[Node3D] = [shown.get_node("Body")]
		for building: int in buildings:
			models.append(shown.building_model(building))
		for model: Node3D in models:
			var details: Array[Node] = model.get_children().filter(
				func(part: Node) -> bool: return part.name.begins_with("Level")
			)
			assert_int(details.size()).is_equal(level - 1)


func _actions() -> PortActions:
	var actions: PortActions = auto_free(preload("res://game/ports/port_actions.tscn").instantiate())
	add_child(actions)
	actions.show_view(PlayerView.capture(_state, 1))
	actions.show_selected(_port.id)
	actions.set_builder((_state.settlers.values()[0] as Settlers).id)
	return actions
