extends GdUnitTestSuite
## L'équipe des champs et des chantiers : chacun fait le geste de sa tâche.


func test_each_resource_has_its_own_gesture_and_building_uses_a_hammer() -> void:
	var expected: Dictionary[int, LabourersNode.Task] = {
		Goods.WOOD: LabourersNode.Task.AXE,
		Goods.STONE: LabourersNode.Task.PICK,
		Goods.GOLD: LabourersNode.Task.PICK,
		Goods.FOOD: LabourersNode.Task.SCYTHE,
		Goods.SPICES: LabourersNode.Task.BASKET,
		Goods.FURS: LabourersNode.Task.GUN,
		Goods.NONE: LabourersNode.Task.HAMMER,
	}
	assert_array(LabourersNode.TASKS.keys()).contains_exactly_in_any_order(Goods.NATURAL)
	var node: LabourersNode = _labourers()
	assert_array(_figures(node)).has_size(4)
	for goods: int in expected:
		node.show_work(Vector3.ZERO, Vector2.RIGHT, goods)
		assert_int(node.task()).is_equal(expected[goods])
		for figure: MeshInstance3D in _figures(node):
			var task: Variant = figure.get_instance_shader_parameter(&"task")
			# Un nombre à virgule serait mal lu par le shader.
			assert_int(typeof(task)).is_equal(TYPE_INT)
			assert_int(task).is_equal(expected[goods])


func test_they_walk_to_their_place_then_wait() -> void:
	var node: LabourersNode = _labourers()
	node.show_wait(Vector3(3, 0, 0))
	await await_millis(300)
	assert_float(node.position.x).is_greater(0.5)
	assert_float(
		(_figures(node)[0] as MeshInstance3D).get_instance_shader_parameter(&"walk")
	).is_greater(0.0)
	assert_bool(node.is_working()).is_false()


## Ceux qui manquent reviennent, mais personne ne change pendant le chemin du soir.
func test_only_the_wanted_hands_are_there() -> void:
	var node: LabourersNode = _labourers()
	for count: int in [0, 1, 3, 4, 2]:
		node.show_hands(count)
		assert_int(_shown(node)).is_equal(count)
	node.go_home([Vector3.ZERO, Vector3(5, 0, 0)] as Array[Vector3], false)
	node.show_hands(4)
	assert_int(_shown(node)).is_equal(2)


func _shown(node: LabourersNode) -> int:
	return _figures(node).filter(func(figure: Node3D) -> bool: return figure.visible).size()


func _labourers() -> LabourersNode:
	var node: LabourersNode = auto_free(WorksiteDisplay.WORKERS_SCENE.instantiate())
	add_child(node)
	node.set_faction(Faction.FRENCH)
	return node


func _figures(node: LabourersNode) -> Array[Node]:
	return node.get_node("Figures").find_children("*", "MeshInstance3D", true, false)
