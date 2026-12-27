extends GdUnitTestSuite
## Le moulin à vent d'un champ : au niveau 3, plus grand au niveau 5, et immobile la nuit.

const FACTIONS: Array[int] = [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]


func after_test() -> void:
	DayLight.is_rest = false


func test_only_a_food_farm_gets_a_mill_from_level_three() -> void:
	for faction: int in FACTIONS:
		for goods: int in FarmhouseModels.TRADES:
			for level: int in range(1, Balance.MAX_LEVEL + 1):
				var house: FarmhouseNode = _house(faction, level, goods)
				assert_bool(_vanes_of(house) != null).is_equal(goods == Goods.FOOD and level >= 3)


func test_the_mill_grows_at_level_five_in_the_style_of_its_camp() -> void:
	var seen: Dictionary[PackedScene, bool] = {}
	for faction: int in FACTIONS:
		var small: PackedScene = FarmhouseModels.mill_scene(faction, Goods.FOOD, 3)
		var great: PackedScene = FarmhouseModels.mill_scene(faction, Goods.FOOD, 5)
		assert_object(FarmhouseModels.mill_scene(faction, Goods.FOOD, 4)).is_same(small)
		assert_float(_height_of(great)).is_greater(_height_of(small) * 1.2)
		seen[small] = true
		seen[great] = true
	assert_int(seen.size()).is_equal(6)


func test_the_sails_turn_by_day_and_stop_at_night() -> void:
	var house: FarmhouseNode = _house(Faction.FRENCH, 3, Goods.FOOD)
	assert_bool(_turns(house)).is_true()
	DayLight.is_rest = true
	for step: int in 40:
		_life_of(house)._process(0.2)
	assert_bool(_turns(house)).is_false()
	DayLight.is_rest = false
	assert_bool(_turns(house)).is_true()


## Les ailes passent au-dessus de la cour sans rien traverser.
func test_the_sails_touch_nothing() -> void:
	for faction: int in FACTIONS:
		for level: int in [3, 4, 5]:
			var house: FarmhouseNode = _house(faction, level, Goods.FOOD)
			var vanes: Node3D = _vanes_of(house)
			var span: float = 0.0
			for part: MeshInstance3D in vanes.find_children("*", "MeshInstance3D", true, false):
				span = maxf(span, part.get_aabb().end.x)
			var solid := TriangleMesh.new()
			var faces := PackedVector3Array()
			for part: MeshInstance3D in house.find_children("*", "MeshInstance3D", true, false):
				if vanes.is_ancestor_of(part) or part.get_parent() is TownLife or part is LanternGlow:
					continue
				for corner: Vector3 in part.mesh.get_faces():
					faces.append(part.global_transform * corner)
			solid.create_from_faces(faces)
			for step: int in 48:
				var way := Vector3.RIGHT.rotated(Vector3.BACK, TAU * step / 48.0)
				var from: Vector3 = vanes.to_global(way * 0.4 + Vector3.BACK * 0.05)
				var to: Vector3 = vanes.to_global(way * span + Vector3.BACK * 0.05)
				assert_dict(solid.intersect_segment(from, to)).override_failure_message(
					"Camp %d, niveau %d : une aile touche à %d°" % [faction, level, step * 360 / 48]
				).is_empty()


func _house(faction: int, level: int, goods: int) -> FarmhouseNode:
	var house: FarmhouseNode = auto_free(FarmhouseNode.new())
	add_child(house)
	house.show_house(faction, level, goods)
	return house


func _life_of(house: FarmhouseNode) -> TownLife:
	return house.find_children("*", "TownLife", true, false)[0]


func _vanes_of(house: FarmhouseNode) -> Node3D:
	return _life_of(house)._vanes


func _turns(house: FarmhouseNode) -> bool:
	var before: Basis = _vanes_of(house).basis
	_life_of(house)._process(0.5)
	return not _vanes_of(house).basis.is_equal_approx(before)


func _height_of(scene: PackedScene) -> float:
	var model: Node3D = auto_free(scene.instantiate())
	var top: float = 0.0
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		top = maxf(top, (part.transform * part.get_aabb()).end.y)
	return top
