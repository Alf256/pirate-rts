extends GdUnitTestSuite
## Améliorations du port et des bâtiments, et détails ajoutés aux modèles.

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
	assert_object(actions.button_for(BuildingSystem.ORDERS[Building.TOWER])).is_not_null()
	_port.add_building(Building.TOWER, PLACE)
	_port.add_building(Building.SAWMILL, -PLACE)
	actions.show_view(PlayerView.capture(_state, 1))
	assert_object(actions.button_for(BuildingSystem.ORDERS[Building.TOWER])).is_null()
	# Une deuxième scierie ou une meilleure : au joueur de choisir.
	assert_object(actions.button_for(BuildingSystem.ORDERS[Building.SAWMILL])).is_not_null()


func test_a_building_says_what_its_next_level_brings() -> void:
	_port.stockpile = {Goods.WOOD: 9, Goods.STONE: 9, Goods.FOOD: 9}
	_port.add_building(Building.TOWER, PLACE)
	var tower: BarAction = _tower()
	assert_str(tower.description()).contains("Tour niv. 2").contains("2 canons de plus").contains(
		"1 canon de plus"
	)
	assert_str(tower.refusal).is_empty()
	assert_str(tower.order.type).is_equal(UpgradeSystem.UPGRADE_BUILDING)
	assert_vector(tower.order.target).is_equal(PLACE)
	TestMaps.start_works(_state, _port, Worksite.Kind.UPGRADE, PLACE)
	assert_str(_tower().refusal).is_equal(PortActions.UNDER_WAY)
	_state.worksites.clear()
	_port.building_levels[0] = 4
	assert_str(_tower().description()).contains("Tour niv. 5").contains("2:30").contains(
		"Prix : 6 bois, 5 pierres, 1 rhum, 1 toile"
	).contains("5 canons de plus").contains("4 canons de plus")
	_port.building_levels[0] = 5
	assert_str(_tower().description()).contains("Niveau maximum").contains("5 canons")


## Un port ne tire pas avant sa petite tour : ses premiers niveaux n'en parlent pas.
func test_a_port_only_speaks_of_its_shots_once_it_has_a_gun() -> void:
	var view: PlayerView = PlayerView.capture(_state, 1)
	for level: int in range(1, Balance.MAX_LEVEL + 1):
		var text: String = BuildingActions.describe_level(view, Building.NONE, level)
		assert_str(text).contains("charrettes de chantier")
		if level < Balance.new().port_gun_level:
			assert_str(text).not_contains("tirs").not_contains("dégâts")
		else:
			assert_str(text).contains("tirs à").contains("dégâts")


func test_every_level_adds_a_detail_to_the_model() -> void:
	var display: PortDisplay = auto_free(PortDisplay.new())
	add_child(display)
	display.setup(SeaMap.open_sea(), func(_point: Vector2) -> float: return 1.0)
	# La scierie change de logis au lieu de gagner un détail (`farmhouse_scene_test`).
	var buildings: Array[int] = Building.of_faction(Faction.FRENCH).filter(
		func(building: int) -> bool: return building != Building.SAWMILL
	)
	for building: int in buildings:
		# Hors de son aile, un entrepôt est un grenier de village.
		_port.add_building(building, (
			PortExtension.place_of(_state.map, _port.position, building)
			if building == Building.WAREHOUSE else Vector2.from_angle(building) * 14.0
		))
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


func _tower() -> BarAction:
	return BuildingActions.upgrade_of(PlayerView.capture(_state, 1), _port, 0)


func _actions() -> PortActions:
	var actions: PortActions = auto_free(preload("res://game/ports/port_actions.tscn").instantiate())
	add_child(actions)
	actions.show_view(PlayerView.capture(_state, 1))
	actions.show_selected(_port.id)
	return actions
