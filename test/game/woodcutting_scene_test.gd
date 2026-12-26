extends GdUnitTestSuite
## Le joueur voit tomber les arbres que l'on abat, et seulement ceux-là.

const PORT: Vector2 = Vector2.ZERO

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


func test_felled_trees_leave_a_clearing() -> void:
	var tree: int = _nearest_tree()
	var place: Vector2 = _map.forest().position_of(tree)
	var trees: PackedInt32Array = _map.forest().near(place, 4.0)
	assert_int(trees.size()).is_greater(1)
	for cut: int in trees:
		assert_bool(_is_shown(cut)).is_true()
	Woodcutting.fell(_simulation._state, trees)
	await await_millis(200)
	for near: int in _map.forest().near(place, 12.0):
		assert_bool(_is_shown(near)).is_equal(near not in trees)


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


