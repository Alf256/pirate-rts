extends GdUnitTestSuite
## Bâtiments abîmés et ports pris dans la scène de partie.

const PLAYER_ID: int = 1
const ENEMY_ID: int = 2
const OTHER_PLACE: Vector2 = Vector2(110, 0)
const TOWER_PLACE: Vector2 = Vector2(80, 0)

var _state: Match
var _client: RecordingClient
var _scene: MatchScene
var _camera: MatchCamera
var _bar: ControlBar
var _ports: PortDisplay
var _own: Port
var _enemy: Port
var _unit: Soldiers


class RecordingClient:
	extends MatchClient
	var orders: Array[Order] = []

	func send_order(order: Order) -> void:
		orders.append(order)


func before_test() -> void:
	var map := SeaMap.open_sea()
	_state = Match.new(Balance.new(), 1000, map)
	_state.add_player(PLAYER_ID, Faction.SPANISH)
	_state.add_player(ENEMY_ID, Faction.PIRATE)
	_state.add_ship(PLAYER_ID, Vector2(-60, 60))
	_own = _state.add_port(PLAYER_ID, Vector2.ZERO)
	_own.add_building(Building.TOWER, Vector2(20, 14))
	_enemy = _state.add_port(ENEMY_ID, OTHER_PLACE)
	_enemy.add_building(Building.TOWER, TOWER_PLACE)
	_enemy.add_building(Building.TAVERN, Vector2(110, 25))
	_unit = _state.add_soldiers(PLAYER_ID, Vector2(62, 4))
	_client = auto_free(RecordingClient.new())
	_scene = TestMatchScene.create()
	_scene.setup(_client, map)
	add_child(auto_free(_scene))
	_show()
	await await_idle_frame()
	_camera = _scene.get_node("MatchCamera")
	_bar = _scene.get_node("Interface/ControlBar")
	_ports = _scene.get_node("PortDisplay")


func test_a_right_click_on_an_enemy_building_attacks_it() -> void:
	_camera.look_at_map(Vector2(70, 0))
	_click(_unit.position, MOUSE_BUTTON_LEFT)
	_click(TOWER_PLACE, MOUSE_BUTTON_RIGHT)
	assert_int(_client.orders.size()).is_equal(1)
	assert_str(_client.orders[0].type).is_equal(LandCombatSystem.ATTACK)
	assert_vector(_client.orders[0].target).is_equal(TOWER_PLACE)


func test_a_damaged_building_shows_a_bar_and_offers_its_repair() -> void:
	_own.building_damage[0] = 40.0
	_own.stockpile = {Goods.WOOD: 1}
	_camera.look_at_map(Vector2.ZERO)
	_click(_own.building_places[0], MOUSE_BUTTON_LEFT)
	_show()
	assert_int(_visible_bars(_own)).is_equal(1)
	var menu: BuildingMenu = _bar.building_menu
	var button: ActionButton = menu.button_for(BuildingActions.REPAIRS[Building.TOWER])
	assert_bool(button.disabled).is_true()
	assert_str(button.tooltip_text).contains("solidité 20/60").contains("Prix : 2 bois")
	_own.stockpile = {Goods.WOOD: 2}
	_show()
	button.pressed.emit()
	assert_str(_client.orders[0].type).is_equal(BuildingRepairSystem.REPAIR)
	assert_vector(_client.orders[0].target).is_equal(_own.building_places[0])
	_own.building_damage[0] = 0.0
	_show()
	assert_int(_visible_bars(_own)).is_equal(0)
	assert_object(menu.button_for(BuildingActions.REPAIRS[Building.TOWER])).is_null()
	assert_object(menu.button_for(BuildingActions.UPGRADES[Building.TOWER])).is_not_null()


func test_a_destroyed_building_disappears() -> void:
	assert_int(_ports.node_for(_enemy.id).building_count()).is_equal(2)
	_enemy.remove_building(0)
	_client.event_received.emit(MatchEvent.create(BuildingRepairSystem.DESTROYED, {
		"building": Building.TOWER, "owner_id": ENEMY_ID, "position": TOWER_PLACE,
	}))
	_show()
	assert_int(_ports.node_for(_enemy.id).building_count()).is_equal(1)
	assert_object(_ports.node_for(_enemy.id).building_model(Building.TOWER)).is_null()


func test_a_captured_port_changes_side_and_can_be_used() -> void:
	_enemy.capturer_id = PLAYER_ID
	_enemy.capture_time_left = 12.0
	_show()
	var label: Label3D = _ports.node_for(_enemy.id).get_node("CaptureLabel")
	assert_bool(label.visible).is_true()
	assert_str(label.text).contains("0:12")
	_state.transfer_port(_enemy, PLAYER_ID)
	_client.event_received.emit(_captured(_enemy, ENEMY_ID, PLAYER_ID))
	_show()
	assert_str(_notice()).is_equal("Vous avez pris %s aux Pirates" % _enemy.port_name)
	assert_bool(_ports.node_for(_enemy.id).get_node("GunArcs").visible).is_false()
	_camera.look_at_map(OTHER_PLACE)
	_click(OTHER_PLACE, MOUSE_BUTTON_LEFT)
	var actions: PortActions = _bar.get_node("%PortMenu/%PortActions")
	# L'Espagnol peut bâtir sa mission, et la taverne prise s'améliore.
	assert_object(actions.button_for(BuildingSystem.ORDERS[Building.MISSION])).is_not_null()
	_click(Vector2(110, 25), MOUSE_BUTTON_LEFT)
	var tavern: BarracksMenu = _bar.get_node("%BarracksMenu")
	assert_object(tavern.button_for(BuildingActions.UPGRADES[Building.TAVERN])).is_not_null()


func test_a_lost_port_closes_its_menu() -> void:
	_camera.look_at_map(Vector2.ZERO)
	_click(_own.position, MOUSE_BUTTON_LEFT)
	var menu: PortMenu = _bar.get_node("%PortMenu")
	assert_bool(menu.visible).is_true()
	_state.transfer_port(_own, ENEMY_ID)
	_client.event_received.emit(_captured(_own, PLAYER_ID, ENEMY_ID))
	_show()
	assert_bool(menu.visible).is_false()
	assert_str(_notice()).is_equal("Les Pirates vous ont pris %s" % _own.port_name)
	_show()


func test_a_click_on_its_name_renames_the_colony() -> void:
	_camera.look_at_map(Vector2.ZERO)
	_click(_own.position, MOUSE_BUTTON_LEFT)
	var name_field: PortNameEditor = _bar.get_node("%PortMenu/%PortPanel/%PortName")
	assert_str(name_field.text).is_equal(_own.port_name)
	name_field.grab_focus()
	name_field.text = "Belle-Rive"
	_show()
	assert_str(name_field.text).is_equal("Belle-Rive")
	name_field.text_submitted.emit(name_field.text)
	assert_str(_client.orders[0].type).is_equal(NamingSystem.RENAME_PORT)
	assert_str(_client.orders[0].text).is_equal("Belle-Rive")
	assert_int(_client.orders[0].target_id).is_equal(_own.id)


func test_the_owner_is_warned_even_when_looking_at_the_port() -> void:
	_camera.look_at_map(_own.position)
	_client.event_received.emit(MatchEvent.create(LandCombatSystem.ALERT, {
		"kind": LandCombatSystem.Kind.PORT, "position": _own.position, "port_name": _own.port_name,
	}))
	assert_str(_notice()).contains("On prend %s" % _own.port_name)


func _captured(port: Port, from_id: int, to_id: int) -> MatchEvent:
	return MatchEvent.create(PortCaptureSystem.CAPTURED, {
		"port_id": port.id, "position": port.position, "from_id": from_id, "to_id": to_id,
	})


func _notice() -> String:
	return (_scene.get_node("Interface/ScorePanel/%Notice") as Label).text


func _visible_bars(port: Port) -> int:
	return _ports.node_for(port.id).find_children("*", "HullBar", true, false).filter(
		func(bar: HullBar) -> bool: return bar.visible
	).size()


func _show() -> void:
	_client.view_received.emit(PlayerView.capture(_state, PLAYER_ID))


func _click(point: Vector2, button: MouseButton) -> void:
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = button
		click.pressed = pressed
		click.position = _camera.unproject_position(MapSpace.to_scene(point))
		get_viewport().push_input(click, true)
