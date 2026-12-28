extends GdUnitTestSuite
## Le moulin à vent d'un champ, dans sa cour agrandie : un modèle par niveau, plus grand, et
## immobile la nuit.

const FACTIONS: Array[int] = [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]


func after_test() -> void:
	DayLight.is_rest = false


func test_the_mill_stands_in_a_wider_yard_once_built() -> void:
	var map: SeaMap = CaribbeanMap.create()
	var field: Deposit = map.deposits.filter(
		func(deposit: Deposit) -> bool: return deposit.goods == Goods.FOOD
	)[0]
	var node: DepositNode = auto_free(
		(load("res://game/deposits/deposit_node.tscn") as PackedScene).instantiate()
	)
	add_child(node)
	node.setup(map.height_at)
	node.position = MapSpace.to_scene(field.position)
	node.show_deposit(field)
	node.show_state(DepositNode.OPENED)
	node.show_turn(map.gate_turn(field, map.nearest_port(field.position)))
	node.show_house(Faction.FRENCH, 1, map.farm_yard(field))
	assert_object(node.wide_fence()).is_null()
	assert_array(node.find_children("*", "YardExtensionNode", true, false)).is_empty()
	node.show_house(Faction.FRENCH, 1, map.farm_yard(field), 0, 2)
	assert_object(node.wide_fence()).is_not_null()
	var mill: YardExtensionNode = node.find_children("*", "YardExtensionNode", true, false)[0]
	assert_int(mill.level()).is_equal(2)
	assert_vector(MapSpace.to_map(mill.global_position)).is_equal_approx(
		map.mill_place(field), Vector2.ONE * 0.01
	)


func test_an_indigo_works_stands_in_the_wider_yard_of_a_quarry() -> void:
	var map: SeaMap = CaribbeanMap.create()
	for quarry: Deposit in map.deposits:
		if quarry.goods != Goods.STONE:
			continue
		var node: DepositNode = auto_free(
			(load("res://game/deposits/deposit_node.tscn") as PackedScene).instantiate()
		)
		add_child(node)
		node.setup(map.height_at)
		node.position = MapSpace.to_scene(quarry.position)
		node.show_deposit(quarry)
		node.show_state(DepositNode.OPENED)
		var yard: FarmYard = map.farm_yard(quarry)
		for level: int in [1, Balance.MAX_LEVEL]:
			node.show_house(Faction.FRENCH, 1, yard, 0, level)
			assert_object(node.wide_fence()).is_not_null()
			var works: YardExtensionNode = node.find_children("*", "YardExtensionNode", true, false)[0]
			assert_int(works.level()).is_equal(level)
			# Tout tient dans la clôture.
			var domain: FarmDomain = FarmDomain.of_yard(quarry.position, yard, 0.0, true)
			domain.settle(FarmExtension.INDIGO_WORKS)
			var outline: PackedVector2Array = domain.outline()
			for part: MeshInstance3D in works.find_children("*", "MeshInstance3D", true, false):
				if part.get_parent().is_queued_for_deletion():
					continue
				for corner: Vector3 in part.mesh.get_faces():
					var spot: Vector2 = MapSpace.to_map(part.global_transform * corner)
					if not FarmDomain.encloses(outline, spot):
						fail("%s dépasse de la clôture en %s" % [level, spot - yard.mill_place()])
						return
		node.queue_free()


func test_the_mill_and_its_sails_grow_at_each_level() -> void:
	for faction: int in FACTIONS:
		var height: float = 0.0
		var span: float = 0.0
		for level: int in range(1, Balance.MAX_LEVEL + 1):
			var tall: float = _height_of(FarmhouseModels.mill_scene(faction, level))
			var wide: float = _vanes_of(_mill(faction, level)).scale.x
			assert_float(tall).is_greater(height)
			assert_float(wide).is_greater(span)
			height = tall
			span = wide


func test_the_sails_turn_by_day_and_stop_at_night() -> void:
	var mill: YardExtensionNode = _mill(Faction.FRENCH, 3)
	assert_bool(_turns(mill)).is_true()
	DayLight.is_rest = true
	for step: int in 40:
		_life_of(mill)._process(0.2)
	assert_bool(_turns(mill)).is_false()
	DayLight.is_rest = false
	assert_bool(_turns(mill)).is_true()


## Les ailes frôlent le balcon et l'échelle sans rien traverser.
func test_the_sails_touch_nothing() -> void:
	for faction: int in FACTIONS:
		for level: int in range(1, Balance.MAX_LEVEL + 1):
			var mill: YardExtensionNode = _mill(faction, level)
			var vanes: Node3D = _vanes_of(mill)
			var span: float = 0.0
			for part: MeshInstance3D in vanes.find_children("*", "MeshInstance3D", true, false):
				span = maxf(span, part.get_aabb().end.x)
			var solid := TriangleMesh.new()
			var faces := PackedVector3Array()
			for part: MeshInstance3D in mill.find_children("*", "MeshInstance3D", true, false):
				if vanes.is_ancestor_of(part) or part.get_parent() is TownLife or part is LanternGlow:
					continue
				for corner: Vector3 in part.mesh.get_faces():
					faces.append(part.global_transform * corner)
			solid.create_from_faces(faces)
			for step: int in 48:
				var way := Vector3.RIGHT.rotated(Vector3.BACK, TAU * step / 48.0)
				# Le devant, puis le bord vrillé qui passe le plus près de la tour.
				for depth: float in [0.05, -0.2]:
					var from: Vector3 = vanes.to_global(way * 0.5 + Vector3.BACK * depth)
					var to: Vector3 = vanes.to_global(way * span + Vector3.BACK * depth)
					assert_dict(solid.intersect_segment(from, to)).override_failure_message(
						"Camp %d, niveau %d : une aile touche à %d°" % [faction, level, step * 360 / 48]
					).is_empty()


func _mill(faction: int, level: int) -> YardExtensionNode:
	var mill: YardExtensionNode = auto_free(YardExtensionNode.new())
	add_child(mill)
	mill.show_extension(FarmExtension.MILL, faction, level, 0.0)
	return mill


func _life_of(mill: YardExtensionNode) -> TownLife:
	return mill.find_children("*", "TownLife", true, false)[0]


func _vanes_of(mill: YardExtensionNode) -> Node3D:
	return _life_of(mill)._vanes


func _turns(mill: YardExtensionNode) -> bool:
	var before: Basis = _vanes_of(mill).basis
	_life_of(mill)._process(0.5)
	return not _vanes_of(mill).basis.is_equal_approx(before)


func _height_of(scene: PackedScene) -> float:
	var model: Node3D = auto_free(scene.instantiate())
	var top: float = 0.0
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		top = maxf(top, (part.transform * part.get_aabb()).end.y)
	return top
