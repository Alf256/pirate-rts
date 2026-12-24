extends GdUnitTestSuite
## Sélection au clic et au rectangle, avec plusieurs navires affichés.

const PLAYER_ID: int = 1
const ENEMY_ID: int = 2

var _camera: MatchCamera
var _selection: Selection
var _near: int
var _far: int
var _enemy: int


func before_test() -> void:
	var state := Match.new(Balance.new(), 1000)
	state.add_player(PLAYER_ID, Faction.FRENCH)
	state.add_player(ENEMY_ID, Faction.PIRATE)
	_near = state.add_ship(PLAYER_ID, Vector2.ZERO).id
	_far = state.add_ship(PLAYER_ID, Vector2(25, 0)).id
	_enemy = state.add_ship(ENEMY_ID, Vector2(12, 0)).id
	var client: MatchClient = auto_free(MatchClient.new())
	var scene: MatchScene = preload("res://game/match_scene.tscn").instantiate()
	scene.setup(client, SeaMap.open_sea())
	add_child(auto_free(scene))
	client.view_received.emit(PlayerView.capture(state, PLAYER_ID))
	_camera = scene.get_node("MatchCamera")
	_selection = scene.get_node("Interface/Selection")


func test_click_selects_one_ship_and_clicking_the_sea_clears() -> void:
	_drag(Vector2.ZERO, Vector2.ZERO)
	assert_array(_selection.selected_ids()).contains_exactly([_near])
	_drag(Vector2(25, 0), Vector2(25, 0))
	assert_array(_selection.selected_ids()).contains_exactly([_far])
	_drag(Vector2(-30, 30), Vector2(-30, 30))
	assert_array(_selection.selected_ids()).is_empty()


func test_shift_click_adds_to_the_selection() -> void:
	_drag(Vector2.ZERO, Vector2.ZERO)
	_drag(Vector2(25, 0), Vector2(25, 0), true)
	assert_array(_selection.selected_ids()).contains_exactly_in_any_order([_near, _far])


func test_rectangle_selects_only_own_ships_whatever_its_direction() -> void:
	for corners: Array in [[Vector2(-20, 10), Vector2(45, -10)], [Vector2(45, -10), Vector2(-20, 10)]]:
		_drag(corners[0] as Vector2, corners[1] as Vector2)
		assert_array(_selection.selected_ids()).contains_exactly_in_any_order([_near, _far])


func test_enemy_ship_cannot_be_selected() -> void:
	_drag(Vector2(12, 0), Vector2(12, 0))
	assert_array(_selection.selected_ids()).not_contains([_enemy])


func _drag(from: Vector2, to: Vector2, shift: bool = false) -> void:
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.shift_pressed = shift
		click.position = _camera.unproject_position(MapSpace.to_scene(from if pressed else to))
		_camera.get_viewport().push_input(click, true)
