extends GdUnitTestSuite
## Les colons abattent les arbres désignés d'un clic droit, et le joueur les voit tomber.

const PORT: Vector2 = Vector2.ZERO
## Coin de forêt éloigné du port.
const FAR: Vector2 = Vector2(28, 28)

var _map: SeaMap
var _scene: MatchScene
var _simulation: Simulation


func before_test() -> void:
	_map = SeaMap.open_sea()
	_map.islands = [PackedVector2Array([
		Vector2(-80, -80), Vector2(80, -80), Vector2(80, 80), Vector2(-80, 80),
	])]
	_map.start_ports = [PORT]
	_simulation = Simulation.new(
		MatchConfig.create([Faction.FRENCH], [Vector2(-160, 0)], 1000, _map, [PORT])
	)
	var host := MatchHost.new(_simulation)
	var client := LocalMatchClient.new(host, 1)
	_scene = (load("res://game/match_scene.tscn") as PackedScene).instantiate()
	_scene.setup(client, _map)
	var root: Node = auto_free(Node.new())
	for node: Node in [client, _scene, host]:
		root.add_child(node)
	add_child(root)
	await await_millis(150)


## Du clic droit sur un arbre à la clairière, sans autre bouton.
func test_a_right_click_on_a_tree_opens_a_clearing() -> void:
	var tree: int = _nearest_tree()
	assert_bool(_is_shown(tree)).is_true()
	(_scene.get_node("MatchCamera") as MatchCamera).look_at_map(PORT)
	_select_settlers()
	_click(_map.forest().position_of(tree), MOUSE_BUTTON_RIGHT)
	await await_millis(150)
	var unit: Settlers = _unit()
	assert_int(unit.goods).is_equal(Goods.WOOD)
	assert_array(Array(unit.trees)).contains([tree])
	assert_int(unit.trees.size()).is_equal(Balance.new().trees_per_load)
	_simulation.advance(unit.time_left)
	await await_millis(200)
	for cut: int in unit.trees:
		assert_bool(_is_shown(cut)).is_false()
	assert_int(_port().stock_of(Goods.WOOD)).is_greater(0)


func test_walking_settlers_leave_the_trees_standing_but_open_a_trail() -> void:
	var display: MapDisplay = _scene.get_node("MapDisplay")
	assert_int(_plants_along_the_way(display, FAR)).is_greater(0)
	assert_str(_simulation.submit(1, WoodcuttingSystem.cut_order(
		_unit().id, _map.forest().position_of(_map.forest().near(FAR, 5.0)[0])
	))).is_empty()
	_simulation.advance(FAR.length() / Balance.new().settlers_speed + 1.0)
	await await_millis(200)
	assert_bool(_unit().is_working).is_true()
	assert_int(_plants_along_the_way(display, _unit().position)).is_equal(0)
	assert_bool(_is_shown(_nearest_tree())).is_true()


func _select_settlers() -> void:
	(_scene.get_node("Interface/ControlBar/%PortMenu/%PortPanel") as PortPanel).select(_port().id)
	var panel: SettlersPanel = _scene.get_node("Interface/ControlBar/%SettlersPanel")
	(panel.row_for(_unit().id).get_node("Name") as Button).pressed.emit()


func _port() -> Port:
	return _simulation.view_for(1).own_ports()[0]


func _unit() -> Settlers:
	return _simulation.view_for(1).settlers_of(_port().id)[0]


func _nearest_tree() -> int:
	var nearest: int = Forest.NO_TREE
	for tree: int in _map.forest().reachable(PORT, 20.0):
		if nearest < 0 or (
			_map.forest().position_of(tree).length() < _map.forest().position_of(nearest).length()
		):
			nearest = tree
	return nearest


func _is_shown(tree: int) -> bool:
	for plants: Vegetation in (_scene.get_node("MapDisplay") as MapDisplay)._forests:
		for ranks: PackedInt32Array in plants._trees.values():
			if ranks.has(tree):
				return true
	return false


func _plants_along_the_way(display: MapDisplay, end: Vector2) -> int:
	var count: int = 0
	for plants: Vegetation in display._forests:
		for places: PackedVector2Array in plants._places.values():
			for place: Vector2 in places:
				count += int(
					Geometry2D.get_closest_point_to_segment(
						place, PORT.move_toward(end, 8.0), PORT.move_toward(end, 30.0)
					).distance_to(place) < 0.8
				)
	return count


func _click(point: Vector2, button: MouseButton) -> void:
	var camera: Camera3D = _scene.get_node("MatchCamera")
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = button
		click.pressed = pressed
		click.position = camera.unproject_position(
			MapSpace.to_scene(point) + Vector3.UP * _map.height_at(point)
		)
		get_viewport().push_input(click, true)
