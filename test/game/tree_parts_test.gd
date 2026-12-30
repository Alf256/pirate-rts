extends GdUnitTestSuite
## Un arbre se découpe en un tronc et des paquets de branches, sans rien perdre.


func test_every_species_can_be_limbed() -> void:
	Vegetation.load_models()
	for species: StringName in Forest.TREES:
		var tree: Mesh = Vegetation.model_of(species)
		var parts: TreeParts = TreeParts.of(tree)
		assert_bool(parts.can_be_limbed()).override_failure_message(
			"%s est d'un seul tenant" % species
		).is_true()
		assert_int(parts.bunches.size()).is_between(4, TreeParts.BUNCHES)
		var corners: int = _corners(parts.trunk)
		for bunch: ArrayMesh in parts.bunches:
			corners += _corners(bunch)
		assert_int(corners).is_equal(_corners(tree))
		assert_float(parts.radius).override_failure_message(
			"%s : tronc de %.2f" % [species, parts.radius]
		).is_between(0.03, 0.4)
		assert_float(parts.height).is_greater(0.8)


func _corners(mesh: Mesh) -> int:
	return (mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
