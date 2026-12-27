extends GdUnitTestSuite
## La barre de commande dans la scène de partie, à la souris.

const PLAYER_ID: int = 1
const PORT_PLACE: Vector2 = Vector2(40, 0)

var _state: Match
var _client: RecordingClient
var _scene: MatchScene
var _camera: MatchCamera
var _bar: ControlBar
var _ships: Array[int] = []
var _port_id: int


class RecordingClient:
	extends MatchClient
	var orders: Array[Order] = []

	func send_order(order: Order) -> void:
		orders.append(order)


func before_test() -> void:
	_state = Match.new(Balance.new(), 1000)
	_state.add_player(PLAYER_ID, Faction.FRENCH)
	_ships = []
	for index: int in 3:
		_ships.append(_state.add_ship(PLAYER_ID, Vector2(-14 * index, 14 * index)).id)
	_port_id = _state.add_port(PLAYER_ID, PORT_PLACE).id
	_client = auto_free(RecordingClient.new())
	_scene = TestMatchScene.create()
	_scene.setup(_client, SeaMap.open_sea())
	add_child(auto_free(_scene))
	_show()
	await await_idle_frame()
	_camera = _scene.get_node("MatchCamera")
	_bar = _scene.get_node("Interface/ControlBar")


func test_a_port_has_its_menu_and_ships_have_the_bar_but_never_both() -> void:
	assert_bool(_is_shown("Panel")).is_false()
	_click(PORT_PLACE)
	assert_bool(_is_shown("Panel")).is_false()
	assert_bool(_is_shown("PortMenu/%PortPanel")).is_true()
	assert_bool(_is_shown("PortMenu/%PortActions")).is_true()
	_click(Vector2.ZERO)
	assert_bool(_is_shown("PortMenu/%PortPanel")).is_false()
	assert_bool(_is_shown("PortMenu/%PortActions")).is_false()
	assert_bool(_is_shown("ShipPanel")).is_true()
	assert_bool(_is_shown("ShipHelp")).is_true()
	_click(PORT_PLACE)
	assert_bool(_is_shown("PortMenu/%PortPanel")).is_true()
	assert_bool(_is_shown("ShipPanel")).is_false()


func test_without_selection_only_the_minimap_remains() -> void:
	_select([_ships[0]])
	await await_idle_frame()
	var covered: Rect2 = _panel().get_global_rect()
	assert_float(covered.get_area()).is_less(0.15 * _scene.get_viewport().get_visible_rect().get_area())
	assert_bool(covered.intersects(_bar.minimap.get_global_rect())).is_false()
	_click(Vector2(-60, -60))
	assert_bool(_is_shown("Panel")).is_false()
	assert_bool(_is_shown("Minimap")).is_true()
	# La carte reçoit les clics donnés là où était le panneau.
	_select([_ships[0]])
	(_scene.get_node("Interface/ControlBar/%Panel") as Control).hide()
	_push(covered.get_center(), MOUSE_BUTTON_RIGHT)
	assert_array(_client.orders).has_size(1)


func test_one_ship_shows_its_state_and_several_show_one_card_each() -> void:
	_state.ships[_ships[0]].hull = 60.0
	_state.ships[_ships[0]].cargo = Goods.RUM
	_state.ships[_ships[0]].has_explorer = true
	_show()
	_select([_ships[0]])
	var panel: ShipPanel = _bar.get_node("%ShipPanel")
	assert_str((panel.get_node("%HullText") as Label).text).is_equal("Coque 60/%d" % int(Balance.new().max_hull))
	assert_str((panel.get_node("%Hold") as GoodsCounts).text_for(Goods.RUM)).is_equal("Rhum")
	assert_str((panel.get_node("%HoldText") as Label).text).contains("Explorateur")
	_select(_ships)
	assert_bool((panel.get_node("%Single") as Control).visible).is_false()
	var names: Array = _shown_cards(panel).map(
		func(card: ShipCard) -> String: return (card.get_node("%Name") as Label).text
	)
	assert_array(names).contains_exactly(
		_ships.map(func(id: int) -> String: return _state.ships[id].ship_name)
	)
	_state.ships.erase(_ships[2])
	_show()
	assert_int(_shown_cards(panel).size()).is_equal(2)


## Les lignes des canons et des munitions tiennent dans l'onglet : la barre ne grandit pas.
func test_the_bar_keeps_its_size_near_a_yard() -> void:
	var port: Port = _state.ports[_port_id]
	port.add_building(Building.SHIPYARD, PORT_PLACE + Vector2(0, -12))
	port.armory = {GunType.HEAVY_CANNON: 5, GunType.GREAT_CULVERIN: 5}
	_state.ships[_ships[0]].position = PORT_PLACE + Vector2(-15, 0)
	_state.ships[_ships[0]].anchor = 0.5
	_show()
	_bar.set_selected(_ships.slice(0, 1))
	for tab: ShipPanel.Tab in ShipPanel.Tab.values():
		_bar.get_node("%ShipPanel").show_tab(tab)
		await await_idle_frame()
		await await_idle_frame()
		assert_bool((_bar.get_node("%ShipPanel/%GunRack") as Control).is_visible_in_tree()).is_equal(
			tab == ShipPanel.Tab.ARMS
		)
		assert_float(_panel().size.x).override_failure_message(
			"%d : %s" % [tab, _panel().size]
		).is_less_equal(560.0)
		assert_float(_panel().size.y).override_failure_message(
			"%d : %s" % [tab, _panel().size]
		).is_less_equal(126.0)


func test_the_bar_stays_small_for_ships_soldiers_and_groups() -> void:
	var port: Port = _state.ports[_port_id]
	port.stockpile = {Goods.WOOD: 9, Goods.STONE: 9, Goods.CLOTH: 9}
	_state.ships[_ships[0]].position = PORT_PLACE + Vector2(-15, 0)
	# Le bouton de tir s'ajoute à la ligne des munitions : le cas le plus large.
	_state.ships[_ships[0]].fire_stance = FireStance.ON_COMMAND
	# Et celui de l'ancre, avec son attente.
	_state.ships[_ships[0]].anchor = 0.5
	var units: Array[int] = []
	for index: int in 2:
		units.append(_state.add_soldiers(PLAYER_ID, PORT_PLACE + Vector2(0, 5 * index)).id)
	_show()
	for choice: Array in [
		[1, 0, Vector2(560, 126)], [3, 0, Vector2(560, 76)],
		[0, 1, Vector2(450, 80)], [0, 2, Vector2(450, 80)], [3, 2, Vector2(890, 80)],
	]:
		_bar.set_selected(_ships.slice(0, choice[0]))
		_bar.select_soldiers(units.slice(0, choice[1]))
		await await_idle_frame()
		await await_idle_frame()
		var most: Vector2 = choice[2]
		assert_float(_panel().size.x).override_failure_message(
			"%s : %s" % [choice, _panel().size]
		).is_less_equal(most.x)
		assert_float(_panel().size.y).override_failure_message(
			"%s : %s" % [choice, _panel().size]
		).is_less_equal(most.y)


## Avec des soldats, le navire n'a que sa fiche ; seul, il retrouve son onglet.
func test_a_ship_and_soldiers_together_leave_the_compass_free() -> void:
	var port: Port = _state.ports[_port_id]
	port.add_building(Building.SHIPYARD, PORT_PLACE + Vector2(0, -12))
	port.armory = {GunType.HEAVY_CANNON: 15, GunType.GREAT_CULVERIN: 15, Ammo.CHAIN_SHOT: 300}
	_state.ships[_ships[0]].position = PORT_PLACE + Vector2(-15, 0)
	var units: Array[int] = []
	for index: int in 2:
		units.append(_state.add_soldiers(PLAYER_ID, PORT_PLACE + Vector2(0, 5 * index)).id)
	_show()
	var panel: ShipPanel = _bar.get_node("%ShipPanel")
	panel.show_tab(ShipPanel.Tab.ARMS)
	_bar.set_selected(_ships.slice(0, 1))
	_bar.select_soldiers(units)
	await await_idle_frame()
	await await_idle_frame()
	assert_int(_shown_cards(panel).size()).is_equal(1)
	assert_bool(_panel().get_global_rect().intersects(
		_bar.wind_rose.get_global_rect()
	)).override_failure_message(str(_panel().size)).is_false()
	_bar.select_soldiers([])
	assert_bool((panel.get_node("%GunRack") as Control).is_visible_in_tree()).is_true()


## Le cas le plus large : un module et quatre classes à choisir.
func test_the_class_choice_leaves_the_compass_free() -> void:
	_state.ships[_ships[0]].ship_class = ShipClass.SMALL
	_state.ships[_ships[0]].experience = 3
	_show()
	_bar.set_selected(_ships.slice(0, 1))
	await await_idle_frame()
	await await_idle_frame()
	assert_bool((_bar.get_node("%ShipPanel/%ShipClassChoice") as Control).is_visible_in_tree()).is_true()
	assert_bool(_panel().get_global_rect().intersects(_bar.wind_rose.get_global_rect())).is_false()


func test_repairing_shows_its_price_before_the_player_pays() -> void:
	var balance := Balance.new()
	var ship: Ship = _state.ships[_ships[0]]
	_select([_ships[0]])
	var button: ActionButton = _bar.get_node("%ShipPanel/%Repair")
	assert_bool(button.disabled).is_true()
	ship.hull = balance.max_hull_of(ship) - balance.repair_hull * 1.5
	_state.ports[_port_id].stockpile = {}
	_show()
	assert_bool(button.disabled).is_true()
	assert_str(button.tooltip_text).contains("Prix : 2 bois").contains("Il manque")
	_state.ports[_port_id].stockpile = {Goods.WOOD: 1}
	_show()
	assert_bool(button.disabled).is_false()
	button.pressed.emit()
	assert_str(_client.orders[0].type).is_equal(RepairSystem.REPAIR)
	assert_array(_client.orders[0].ship_ids).is_equal([_ships[0]])
	assert_bool(_scene.get_viewport().get_visible_rect().encloses(_panel().get_global_rect())).is_true()


func test_a_ship_near_its_port_chooses_between_two_modules() -> void:
	var ship: Ship = _state.ships[_ships[0]]
	var port: Port = _state.ports[_port_id]
	port.stockpile = {Goods.WOOD: 3, Goods.STONE: 1}
	port.add_building(Building.SAWMILL, port.position + Vector2(-20, 0))
	ship.position = port.position + Vector2(_state.balance.port_repair_range * 2.0, 0)
	_show()
	_select([_ships[0]])
	var choice: ModuleChoice = _bar.get_node("%ShipPanel/%ModuleChoice")
	assert_int(choice.get_child_count()).is_equal(2)
	var hold: ActionButton = choice.get_child(0)
	assert_str(hold.tooltip_text).contains("Approchez-le")
	ship.position = port.position + Vector2(15, 0)
	_show()
	assert_bool(hold.disabled).is_false()
	assert_str(hold.tooltip_text).contains("1 cargaison de plus").contains("Prix : 3 bois, 1 pierre")
	assert_str((choice.get_child(1) as ActionButton).tooltip_text).contains("+15 %").contains("toile")
	hold.pressed.emit()
	assert_str(_client.orders[0].type).is_equal(
		ModuleSystem.ORDERS[ShipModule.LARGE_HOLD]
	)
	ship.modules = [ShipModule.LARGE_HOLD]
	ship.level = 1
	_show()
	assert_bool(choice.visible).is_false()
	assert_str((_bar.get_node("%ShipPanel/%Modules") as Label).text).is_equal("Grande cale")


func test_an_arsenal_offers_to_change_a_module_already_installed() -> void:
	var ship: Ship = _state.ships[_ships[0]]
	var port: Port = _state.ports[_port_id]
	port.stockpile = {Goods.WOOD: 3, Goods.CLOTH: 1}
	port.add_building(Building.ROYAL_ARSENAL, port.position + Vector2(-20, 0))
	ship.position = port.position + Vector2(15, 0)
	ship.level = 1
	ship.modules = [ShipModule.LARGE_HOLD]
	_show()
	_select([_ships[0]])
	var choice: ModuleChoice = _bar.get_node("%ShipPanel/%ModuleChoice")
	assert_bool(choice.visible).is_true()
	assert_int(choice.get_child_count()).is_equal(1)
	var sails: ActionButton = choice.get_child(0)
	assert_bool(sails.disabled).is_false()
	# 1 bois et 1 toile, une ressource de moins.
	assert_str(sails.tooltip_text).contains("À la place de : Grande cale").contains("Prix : 1 toile")
	ship.hold.resize(_state.balance.holds_of(ship))
	ship.hold.fill(Goods.FURS)
	_show()
	assert_str(sails.tooltip_text).contains("Décharge")


func test_the_price_shows_the_gold_really_paid() -> void:
	var port: Port = _state.ports[_port_id]
	port.stockpile = {Goods.GOLD: 5, Goods.WOOD: 1}
	port.add_building(Building.MINT, port.position + Vector2(-20, 0))
	port.add_building(Building.SAWMILL, port.position + Vector2(-20, 20))
	var action := BarAction.new()
	action.ask_price({Goods.WOOD: 3, Goods.STONE: 1}, PlayerView.capture(_state, 1), port)
	assert_str(action.refusal).is_empty()
	assert_str(action.description()).contains("Prix : 1 bois, 2 or").contains("remplace 2 bois, 1 pierre")


func test_clicking_the_bar_neither_orders_nor_selects() -> void:
	_select(_ships)
	await await_idle_frame()
	for button: MouseButton in [MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_LEFT]:
		for share: float in [0.05, 0.5, 0.95]:
			_push(_panel().get_global_rect().position + _panel().size * share, button)
		_push(Vector2(500, 20), button)
	assert_array(_client.orders).is_empty()
	assert_array((_scene.get_node("Interface/Selection") as Selection).selected_ids()).has_size(3)


func test_a_port_builds_several_works_at_once() -> void:
	var port: Port = _state.ports[_port_id]
	port.stockpile = {Goods.WOOD: 9, Goods.STONE: 9, Goods.GOLD: 9, Goods.FURS: 9}
	TestMaps.start_works(
		_state, port, Worksite.Kind.BUILDING, PORT_PLACE + Vector2(12, 0), Building.WAREHOUSE
	)
	_show()
	_click(PORT_PLACE)
	var actions: PortActions = _bar.get_node("%PortMenu/%PortActions")
	var wanted: Array = []
	_bar.place_wanted.connect(func(building: int, port_id: int) -> void:
		wanted.append([building, port_id])
	)
	actions.button_for(BuildingSystem.ORDERS[Building.TOWER]).pressed.emit()
	assert_array(wanted).is_equal([[Building.TOWER, _port_id]])
	var warehouse: ActionButton = actions.button_for(BuildingSystem.ORDERS[Building.WAREHOUSE])
	assert_bool(warehouse.disabled).is_true()
	assert_str(warehouse.tooltip_text).contains(PortActions.UNDER_WAY)


func test_five_works_fit_beside_the_menu() -> void:
	for index: int in 5:
		TestMaps.start_works(
			_state, _state.ports[_port_id], Worksite.Kind.BUILDING,
			PORT_PLACE + Vector2(20 * index, 20), Building.TOWER
		)
	_show()
	_click(PORT_PLACE)
	await await_millis(100)
	var works: WorksitesPanel = _bar.get_node("%PortMenu/%WorksitesPanel")
	# Une ligne chacun, sous celle des charrettes.
	assert_int(works.get_child_count()).is_equal(6)
	assert_float(works.get_combined_minimum_size().y).is_less_equal(works.size.y)
	var covered: Rect2 = (_bar.get_node("%PortMenu") as PortMenu).side_rect()
	assert_bool(_scene.get_viewport().get_visible_rect().encloses(covered)).is_true()
	assert_bool(covered.intersects(_bar.minimap.get_global_rect())).is_false()


func test_the_view_is_centered_below_the_top_bar() -> void:
	_camera.look_at_map(PORT_PLACE)
	var top: float = (_scene.get_node("Interface/ScorePanel") as ScorePanel).bar_height()
	assert_float(_camera.unproject_position(MapSpace.to_scene(PORT_PLACE)).y).is_equal_approx(
		(top + _scene.get_viewport().get_visible_rect().size.y) / 2.0, 1.5
	)


func _panel() -> PanelContainer:
	return _bar.get_node("%Panel")


func _show() -> void:
	_client.view_received.emit(PlayerView.capture(_state, PLAYER_ID))


func _is_shown(part: String) -> bool:
	return (_bar.get_node("%" + part) as Control).is_visible_in_tree()


func _shown_cards(panel: ShipPanel) -> Array[Node]:
	return panel.get_node("%Cards").get_children().filter(
		func(card: ShipCard) -> bool: return card.visible
	)


func _select(ship_ids: Array[int]) -> void:
	(_scene.get_node("Interface/Selection") as Selection)._select(ship_ids)


func _click(point: Vector2) -> void:
	_push(_camera.unproject_position(MapSpace.to_scene(point)), MOUSE_BUTTON_LEFT)


func _push(at: Vector2, button: MouseButton) -> void:
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = button
		click.pressed = pressed
		click.position = at
		get_viewport().push_input(click, true)
