extends GdUnitTestSuite
## Vérifie la fondation du clic sur l'emplacement jusqu'au port affiché.

var _simulation: Simulation
var _scene: MatchScene


func before_test() -> void:
	var map: SeaMap = SeaMap.open_sea()
	map.port_sites = [Vector2.ZERO]
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH], [Vector2(11, 11)], 1000, map, [Vector2(-400, 0)]
	))
	var host := MatchHost.new(_simulation)
	var client := LocalMatchClient.new(host, 1)
	_scene = (load("res://game/match_scene.tscn") as PackedScene).instantiate()
	_scene.setup(client, map)
	var root: Node = auto_free(Node.new())
	for node: Node in [client, _scene, host]:
		root.add_child(node)
	add_child(root)
	await await_millis(200)


func test_right_click_on_a_site_founds_a_port() -> void:
	var site_id: int = _simulation.view_for(1).port_sites.keys()[0]
	var sites: PortSiteDisplay = _scene.get_node("PortSiteDisplay")
	_order_founding()
	await await_millis(500)
	var label: Label3D = sites.node_for(site_id).get_node("Label")
	assert_bool(label.visible).is_true()
	assert_str(label.text).contains("Français").contains("%")
	_simulation.advance(12.0)
	await await_millis(200)
	assert_object(sites.node_for(site_id)).is_null()
	assert_int(_scene.get_node("PortDisplay").get_child_count()).is_equal(2)


func test_refusal_is_explained_on_screen() -> void:
	_simulation._state.add_port(1, Vector2(-400, 100))
	_order_founding()
	var notice: Label = _scene.get_node("Interface/ScorePanel/%Notice")
	assert_bool(notice.visible).is_true()
	assert_str(notice.text).contains("Limite")


func _order_founding() -> void:
	_click(Vector2(11, 11), MOUSE_BUTTON_LEFT)
	_click(Vector2.ZERO, MOUSE_BUTTON_RIGHT)


func _click(point: Vector2, button: MouseButton) -> void:
	var viewport: Viewport = _scene.get_viewport()
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = button
		click.pressed = pressed
		click.position = viewport.get_camera_3d().unproject_position(MapSpace.to_scene(point))
		viewport.push_input(click, true)
