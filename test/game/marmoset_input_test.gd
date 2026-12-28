extends GdUnitTestSuite
## Le clic droit d'un dresseur dans la scène de partie, et l'alerte d'un port volé.

const PLAYER_ID: int = 1
const ENEMY_ID: int = 2
const ENEMY_PLACE: Vector2 = Vector2(110, 0)
const TOWER_PLACE: Vector2 = Vector2(88, 0)

var _state: Match
var _client: RecordingClient
var _scene: MatchScene
var _camera: MatchCamera
var _trainer: Soldiers
var _warrior: Soldiers


class RecordingClient:
	extends MatchClient
	var orders: Array[Order] = []

	func send_order(order: Order) -> void:
		orders.append(order)


func before_test() -> void:
	var map := SeaMap.open_sea()
	_state = Match.new(Balance.new(), 1000, map)
	_state.add_player(PLAYER_ID, Faction.ISLANDER)
	_state.add_player(ENEMY_ID, Faction.PIRATE)
	_state.add_port(PLAYER_ID, Vector2.ZERO)
	var enemy: Port = _state.add_port(ENEMY_ID, ENEMY_PLACE)
	enemy.add_building(Building.TOWER, TOWER_PLACE)
	_trainer = _state.add_soldiers(PLAYER_ID, Vector2(64, 4), SoldiersWeapon.MARMOSETS)
	_warrior = _state.add_soldiers(PLAYER_ID, Vector2(64, -12))
	_client = auto_free(RecordingClient.new())
	_scene = TestMatchScene.create()
	_scene.setup(_client, map)
	add_child(auto_free(_scene))
	_client.view_received.emit(PlayerView.capture(_state, PLAYER_ID))
	await await_idle_frame()
	_camera = _scene.get_node("MatchCamera")
	_camera.look_at_map(Vector2(85, 0))


func test_a_right_click_on_an_enemy_port_sends_a_marmoset() -> void:
	_click(_trainer.position, MOUSE_BUTTON_LEFT)
	for place: Vector2 in [ENEMY_PLACE, TOWER_PLACE]:
		_client.orders.clear()
		_click(place, MOUSE_BUTTON_RIGHT)
		assert_int(_client.orders.size()).is_equal(1)
		assert_str(_client.orders[0].type).is_equal(MarmosetSystem.STEAL)
		assert_int(_client.orders[0].target_id).is_equal(_trainer.id)
		assert_vector(_client.orders[0].target).is_equal(ENEMY_PLACE)


func test_a_warrior_beside_him_attacks_as_usual() -> void:
	(_scene.find_children("*", "SoldiersSelection", true, false)[0] as SoldiersSelection).choose(
		[_trainer.id, _warrior.id] as Array[int]
	)
	_click(TOWER_PLACE, MOUSE_BUTTON_RIGHT)
	var sent: Dictionary[int, StringName] = {}
	for order: Order in _client.orders:
		sent[order.target_id] = order.type
	assert_dict(sent).is_equal({
		_trainer.id: MarmosetSystem.STEAL, _warrior.id: LandCombatSystem.ATTACK,
	})


func test_the_owner_of_a_robbed_port_is_told_what_and_where() -> void:
	_client.event_received.emit(MatchEvent.create(LandCombatSystem.ALERT, {
		"kind": LandCombatSystem.Kind.THEFT, "position": ENEMY_PLACE, "port_name": "Tortuga",
		"goods": Goods.WOOD,
	}))
	assert_str(_notice()).contains("Un ouistiti vole 1 bois à Tortuga")


func _notice() -> String:
	return (_scene.get_node("Interface/ScorePanel/%Notice") as Label).text


func _click(point: Vector2, button: MouseButton) -> void:
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = button
		click.pressed = pressed
		click.position = _camera.unproject_position(MapSpace.to_scene(point))
		get_viewport().push_input(click, true)
