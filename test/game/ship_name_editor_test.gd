extends GdUnitTestSuite
## Renommer un navire, du clic au nom affiché, sans déplacer la caméra.

var _scene: MatchScene
var _camera: MatchCamera
var _ship: ShipNode
var _editor: ShipNameEditor
var _field: LineEdit


func before_test() -> void:
	var balance := Balance.new()
	var host := MatchHost.new(Simulation.new(MatchConfig.create(
		[Faction.FRENCH], [Vector2.ZERO], balance.target_score,
		SeaMap.open_sea(), [Vector2(900, 0)]
	), balance))
	var client := LocalMatchClient.new(host, 1)
	_scene = (load("res://game/match_scene.tscn") as PackedScene).instantiate()
	_scene.setup(client, SeaMap.open_sea())
	var root: Node = auto_free(Node.new())
	for node: Node in [client, _scene, host]:
		root.add_child(node)
	add_child(root)
	await await_millis(200)
	_camera = _scene.get_node("MatchCamera")
	_ship = (_scene.get_node("FleetDisplay") as FleetDisplay).node_for(1)
	_editor = _scene.get_node("Interface/ControlBar/%ShipPanel").get_node("%ShipNameEditor")
	_field = _editor.get_node("Content/Name")


func test_typed_name_is_shown_on_the_ship_and_keys_do_not_move_the_camera() -> void:
	assert_bool(_editor.visible).is_false()
	_click(_ship.position)
	assert_bool(_editor.visible).is_true()
	assert_str(_field.text).is_equal(_label())
	var center: Vector2 = _camera.center()
	_field.grab_focus()
	_field.text = ""
	for letter: String in "zqsdw":
		_type(letter, true)
	await await_millis(200)
	assert_str(_field.text).is_equal("zqsdw")
	assert_vector(_camera.center()).is_equal(center)
	for letter: String in "zqsdw":
		_type(letter, false)
	_field.text_submitted.emit(_field.text)
	await await_millis(200)
	assert_str(_label()).is_equal("zqsdw")
	assert_bool(_field.has_focus()).is_false()


func test_empty_name_is_explained_and_the_old_one_comes_back() -> void:
	_click(_ship.position)
	var before: String = _label()
	_field.grab_focus()
	_field.text = " "
	(_editor.get_node("Content/Rename") as Button).pressed.emit()
	await await_millis(200)
	assert_str((_scene.get_node("Interface/ScorePanel").get_node("%Notice") as Label).text).contains("vide")
	assert_str(_field.text).is_equal(before)


func test_clicking_the_sea_gives_the_keyboard_back() -> void:
	_click(_ship.position)
	_field.grab_focus()
	_click(_ship.position + Vector3(-30, 0, 30))
	assert_bool(_field.has_focus()).is_false()
	assert_bool(_editor.visible).is_false()


func _label() -> String:
	return (_ship.get_node("NameLabel") as Label3D).text


## Touche enfoncée pour la caméra, et lettre reçue par le champ.
func _type(letter: String, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = OS.find_keycode_from_string(letter.to_upper())
	event.keycode = event.physical_keycode
	event.unicode = letter.unicode_at(0)
	event.pressed = pressed
	Input.parse_input_event(event)


func _click(point: Vector3) -> void:
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = _camera.unproject_position(point)
		_camera.get_viewport().push_input(click, true)
