extends GdUnitTestSuite
## Personnages venus de modèles libres : leur image, leurs noms et leurs membres.

const RESIDENTS: Array[String] = [
	"docker", "woman", "merchant", "gardener", "carpenter", "guard", "fisher", "hen",
]
const WORKERS: Array[String] = [
	"sawyer", "pounder", "weaver", "stirrer", "stacker", "clerk", "cooper", "sweeper",
]
## Plus grand numéro de membre, d'outil ou de charge que chaque shader connaît.
const LAST_LIMB: Dictionary[String, int] = {"soldiers": 12, "people": 18, "sailors": 13}


func test_every_figure_wears_its_own_painted_picture() -> void:
	var pictures: Array[Texture2D] = []
	for scene: PackedScene in _scenes():
		var model: Node3D = auto_free(FactionModels.create(scene))
		var figures: Array[Node] = model.find_children("*", "MeshInstance3D", true, false)
		var material: ShaderMaterial = (figures[0] as MeshInstance3D).material_override
		var picture: Texture2D = material.get_shader_parameter(FactionModels.PAINT)
		assert_object(picture).override_failure_message(scene.resource_path).is_not_null()
		assert_array(pictures).not_contains([picture])
		pictures.append(picture)
		for figure: MeshInstance3D in figures:
			assert_object(figure.material_override).is_same(material)


func test_every_piece_follows_a_limb_that_the_shader_knows() -> void:
	for scene: PackedScene in _scenes():
		var model: Node3D = auto_free(scene.instantiate())
		for figure: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			var kind: String = figure.mesh.surface_get_material(0).resource_name
			var where: String = "%s : %s" % [scene.resource_path, figure.name]
			assert_bool(LAST_LIMB.has(kind)).override_failure_message(where).is_true()
			var limbs: PackedVector2Array = (
				figure.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
			)
			var low := Vector2.INF
			var high := -Vector2.INF
			for limb: Vector2 in limbs:
				low = low.min(limb)
				high = high.max(limb)
			assert_float(low.x).override_failure_message(where).is_greater_equal(-0.001)
			assert_float(high.x).override_failure_message(where).is_less_equal(1.001)
			assert_float(low.y).override_failure_message(where).is_greater_equal(-0.001)
			assert_float(high.y).override_failure_message(where).is_less(LAST_LIMB[kind] + 1.0)


func test_residents_keep_the_names_that_town_life_looks_for() -> void:
	for faction: int in FactionModels.RESIDENTS:
		var model: Node = auto_free(FactionModels.RESIDENTS[faction].instantiate())
		for role: String in RESIDENTS:
			assert_object(model.find_child(role, true, false)).override_failure_message(role).is_not_null()


func test_workers_keep_the_names_that_town_life_looks_for() -> void:
	for faction: int in FactionModels.WORKERS:
		var model: Node = auto_free(FactionModels.WORKERS[faction].instantiate())
		for role: String in WORKERS:
			assert_object(model.find_child(role, true, false)).override_failure_message(role).is_not_null()


func _scenes() -> Array[PackedScene]:
	var scenes: Array[PackedScene] = []
	for group: Dictionary in [
		FactionModels.LABOURERS, FactionModels.SAILORS, FactionModels.SOLDIERS,
		FactionModels.SPECIALISTS, FactionModels.RESIDENTS, FactionModels.WORKERS,
		FactionModels.CAPTAINS,
	]:
		for faction: int in group:
			# Ceux des Indigènes ne viennent pas de modèles libres : `islander_trail_test` et
			# `islander_crew_test`. L'arme d'une unité spéciale n'est pas un camp.
			if group == FactionModels.SPECIALISTS or faction != Faction.ISLANDER:
				scenes.append(group[faction])
	return scenes
