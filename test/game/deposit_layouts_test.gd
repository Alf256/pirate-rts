extends GdUnitTestSuite
## Les exploitations d'une même ressource ne se ressemblent pas, et tous les joueurs voient la même.

const TICK: float = 0.1
## Un ouvrier, ses bras compris, en unités de carte.
const GIRTH: float = 0.2
const WAIST: float = 0.6
## Ceux d'un champ avancent de front, de part et d'autre de leur chef.
const FRONT: float = 0.81


func test_every_exploitation_has_several_layouts() -> void:
	for goods: int in [Goods.FOOD, Goods.SPICES, Goods.FURS]:
		assert_int(DepositLayouts.MODELS[goods].size()).is_greater_equal(3)
	for goods: int in [Goods.GOLD, Goods.STONE]:
		assert_int(DepositLayouts.MODELS[goods].size()).is_greater_equal(2)


func test_the_layout_depends_on_the_map_alone() -> void:
	var map: SeaMap = CaribbeanMap.create()
	var same: SeaMap = CaribbeanMap.create()
	for index: int in map.deposits.size():
		assert_int(DepositLayouts.of(map, map.deposits[index])).is_equal(
			DepositLayouts.of(same, same.deposits[index])
		)


## Une disposition ne revient qu'une fois les autres posées.
func test_the_layouts_share_the_map() -> void:
	var map: SeaMap = CaribbeanMap.create()
	for goods: int in DepositLayouts.MODELS:
		var counts: Array[int] = []
		counts.resize(DepositLayouts.MODELS[goods].size())
		for deposit: Deposit in map.deposits:
			if deposit.goods == goods:
				counts[DepositLayouts.of(map, deposit)] += 1
		assert_int(counts.max() - counts.min()).override_failure_message(
			"%s : %s" % [GoodsNames.NAMES[goods], counts]
		).is_less_equal(1)


## Au milieu d'un champ, la grange ou le grenier reste à l'écart de ceux qui fauchent.
func test_the_harvesters_never_cross_a_barn() -> void:
	for goods: int in Forest.FIELDS:
		for layout: int in DepositLayouts.MODELS[goods].size():
			var solid: TriangleMesh = _solid_of(DepositLayouts.MODELS[goods][layout] as PackedScene)
			var harvest: CropHarvest = CropHarvest.create(layout)
			var blocked: Dictionary[Vector2, bool] = {}
			for _tick: int in int(CropHarvest.LAP * 2.0 / TICK):
				harvest.advance(TICK)
				for side: float in [-FRONT, 0.0, FRONT]:
					var spot: Vector2 = harvest.stand + harvest.heading().orthogonal() * side
					if _is_blocked(spot, solid):
						blocked[spot.snappedf(0.1)] = true
			assert_array(blocked.keys()).override_failure_message(
				"%s, disposition %d : %s" % [GoodsNames.NAMES[goods], layout, blocked.keys()]
			).is_empty()


func test_two_sawmills_can_differ_and_everyone_sees_the_same() -> void:
	var seen: Dictionary[PackedScene, int] = {}
	for index: int in 60:
		var place := Vector2(index * 7.3 - 200.0, index * 3.1)
		var model: PackedScene = FactionModels.sawmill_at(Faction.FRENCH, place)
		# L'arrondi d'un envoi par le réseau n'y change rien.
		assert_object(FactionModels.sawmill_at(Faction.FRENCH, Vector2(place))).is_same(model)
		seen[model] = seen.get(model, 0) + 1
	assert_int(seen.size()).is_equal(2)
	assert_int(seen.values().min()).is_greater(15)


func _solid_of(scene: PackedScene) -> TriangleMesh:
	var model: Node3D = auto_free(scene.instantiate())
	var faces := PackedVector3Array()
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var material: Material = part.mesh.surface_get_material(0)
		if material != null and material.resource_name == DepositNode.CROPS:
			continue
		for corner: Vector3 in part.mesh.get_faces():
			faces.append(part.transform * corner * ModelScale.DEPOSIT)
	var solid := TriangleMesh.new()
	solid.create_from_faces(faces)
	return solid


func _is_blocked(spot: Vector2, solid: TriangleMesh) -> bool:
	var center: Vector3 = MapSpace.to_scene(spot) + Vector3.UP * WAIST
	for step: int in 4:
		var side: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, step * PI / 4.0) * GIRTH
		if not solid.intersect_segment(center - side, center + side).is_empty():
			return true
	return false
