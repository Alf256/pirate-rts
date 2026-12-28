extends GdUnitTestSuite
## Animaux du style cartoon : mêmes tailles et mêmes mouvements que les autres, avec leurs dessins.


func before_test() -> void:
	ArtStyle.is_cartoon = true


func after_test() -> void:
	ArtStyle.is_cartoon = false


func test_each_whale_keeps_its_size_and_wears_its_drawing() -> void:
	for breed: int in WhaleLook.MODELS:
		var drawn: AABB = _body(WhaleLook.CARTOON_MODELS[breed])
		assert_float(drawn.size.x).is_equal_approx(_body(WhaleLook.MODELS[breed]).size.x, 0.4)
		var node: WhaleNode = auto_free(WhaleNode.new())
		node.wear(breed)
		assert_object(_shader(node)).is_same(AnimalGroup.CARTOON_SHADER)
		assert_object(node.multimesh.mesh).is_same(_mesh(WhaleLook.CARTOON_MODELS[breed]))


## Le souffle sort de la peau, pas de l'air ni de l'intérieur.
func test_the_vent_is_on_the_drawn_back() -> void:
	for breed: int in WhaleLook.VENTS:
		var vent: Vector3 = WhaleLook.VENTS[breed]
		var top: float = -INF
		var arrays: Array = _mesh(WhaleLook.CARTOON_MODELS[breed]).surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var kinds: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		for index: int in points.size():
			var point: Vector3 = points[index]
			# Ni l'encre, ni les vieux harpons.
			if kinds[index].x < 0.5 and absf(point.x - vent.x) < 1.0 and absf(point.z - vent.z) < 0.6:
				top = maxf(top, point.y)
		assert_float(vent.y).is_equal_approx(top, 0.45)


func test_a_caught_whale_keeps_its_drawing() -> void:
	var carcass: Carcass = auto_free(Carcass.moor(WhaleBreed.SPERM, false))
	var body: MeshInstance3D = carcass.get_child(0)
	assert_object(body.mesh).is_same(_mesh(WhaleLook.CARTOON_MODELS[WhaleBreed.SPERM]))
	assert_object((body.material_override as ShaderMaterial).shader).is_same(Carcass.CARTOON_SHADER)


func test_dolphins_and_fish_keep_their_size() -> void:
	assert_float(_body(Pod.CARTOON_MODEL).size.x).is_equal_approx(_body(Pod.MODEL).size.x, 0.3)
	for model: PackedScene in Shoal.CARTOON_MODELS:
		assert_float(_body(model).size.x).is_equal_approx(_body(Shoal.MODEL).size.x, 0.3)


func test_each_shoal_has_one_species() -> void:
	var meshes: Array[Mesh] = []
	for id: int in Shoal.CARTOON_MODELS.size():
		var shoal: Shoal = auto_free(Shoal.new())
		shoal.swim(0.0, id)
		assert_array(meshes).not_contains([shoal.multimesh.mesh])
		meshes.append(shoal.multimesh.mesh)


func test_a_badger_trots_then_digs_or_stands_at_its_stops() -> void:
	var herd: Herd = _herd()
	assert_object(herd.multimesh.mesh).is_same(_mesh(Herd.CARTOON_BADGER))
	var seen: Dictionary[int, bool] = {}
	for second: int in 240:
		var attitude: int = herd.attitude(0, second)
		assert_bool(attitude == 0).is_equal(herd.pace(0, second) > 0.0)
		seen[attitude] = true
	assert_array(seen.keys()).contains_exactly_in_any_order([0, 1, 2])


func test_an_animal_never_changes_attitude_during_a_stop() -> void:
	var herd: Herd = _herd()
	var last: int = herd.attitude(1, 0.0)
	for tick: int in range(1, 2400):
		var now: int = herd.attitude(1, tick * 0.1)
		if now != last:
			assert_bool(now == 0 or last == 0).is_true()
		last = now


func test_the_realistic_badger_has_a_single_attitude() -> void:
	ArtStyle.is_cartoon = false
	var herd: Herd = _herd()
	assert_object(_shader(herd)).is_same(AnimalGroup.SHADER)
	for second: int in 120:
		assert_int(herd.attitude(0, second)).is_equal(0)


func _herd() -> Herd:
	var herd: Herd = auto_free(Herd.new())
	herd.settle(Vector2.ZERO, func(_at: Vector2) -> float: return 2.0, Herd.BADGER)
	return herd


func _shader(group: AnimalGroup) -> Shader:
	return (group.material_override as ShaderMaterial).shader


func _mesh(model: PackedScene) -> Mesh:
	var source: Node = auto_free(model.instantiate())
	return (source.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh


func _body(model: PackedScene) -> AABB:
	return _mesh(model).get_aabb()
