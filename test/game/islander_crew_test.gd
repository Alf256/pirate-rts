extends GdUnitTestSuite
## Équipages indigènes : à bord des navires pris, plus un seul pirate.

const PARTS: Array[String] = ["toon_sailors", "ink_sailors"]
## Dernier membre ou outil que connaît `sailor_limbs.gdshaderinc`.
const LAST_LIMB: int = 13


func test_a_captured_ship_has_an_islander_crew_and_captain() -> void:
	for look: ShipModels.Look in ShipModels.CREW:
		var model: Node3D = auto_free(ShipModels.create(look, Faction.ISLANDER))
		var crew: ShipCrew = ShipCrew.board(model, Faction.ISLANDER, ShipModels.CREW[look])
		var captain: ShipCaptain = ShipCaptain.board(model, Faction.ISLANDER)
		assert_int(crew.sailors().size()).is_greater(0)
		_check_painted(crew, ShipCrew.LOOKS)
		_check_painted(captain, 1)
		captain.wear(true)
		_check_painted(captain, 1)


func test_the_whaleboat_of_a_captured_whaler_is_rowed_by_islanders() -> void:
	var boat: Whaleboat = auto_free(Whaleboat.create(Faction.ISLANDER))
	_check_painted(boat._crew, ShipCrew.LOOKS)


func test_a_captured_ship_sails_under_the_sun() -> void:
	for look: ShipModels.Look in ShipModels.CREW:
		var model: Node3D = auto_free(ShipModels.create(look, Faction.ISLANDER))
		var cloth: ShaderMaterial = (model.find_child("cloth", true, false) as MeshInstance3D).material_override
		assert_object(cloth.get_shader_parameter("cloth")).is_same(ShipModels.ISLANDER_CLOTH)
	for faction: int in FlagshipPennant.FACTION_COLUMNS:
		var cloth: ShaderMaterial = ShipModels.cloth_of(faction)
		assert_object(cloth.get_shader_parameter("cloth")).is_not_same(ShipModels.ISLANDER_CLOTH)
		assert_float(cloth.get_shader_parameter("faction_column")).is_equal(float(FlagshipPennant.FACTION_COLUMNS[faction]))


func test_other_crews_keep_their_painted_picture() -> void:
	for faction: int in FactionModels.SAILORS:
		if faction == Faction.ISLANDER:
			continue
		var model: Node3D = auto_free(ShipModels.create(ShipModels.Look.BRIG, faction))
		var crew: ShipCrew = ShipCrew.board(model, faction, ShipModels.CREW[ShipModels.Look.BRIG])
		for drawing: MultiMeshInstance3D in _drawings_of(crew):
			assert_object(drawing.material_override).is_not_null()


func test_every_piece_follows_a_limb_that_the_shader_knows() -> void:
	for scene: PackedScene in [
		FactionModels.SAILORS[Faction.ISLANDER], FactionModels.CAPTAINS[Faction.ISLANDER]
	]:
		var model: Node3D = auto_free(scene.instantiate())
		for figure: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			for surface: int in figure.mesh.get_surface_count():
				var limbs: PackedVector2Array = figure.mesh.surface_get_arrays(surface)[Mesh.ARRAY_TEX_UV2]
				for limb: Vector2 in limbs:
					if absf(limb.x - 1.0) > 0.01 or absf(limb.y - roundf(limb.y)) > 0.01 or roundi(limb.y) > LAST_LIMB:
						fail("%s suit le membre %s" % [figure.name, limb])
						return


func test_the_grand_chief_stands_on_the_great_pirogue() -> void:
	var model: Node3D = auto_free(ShipModels.create(ShipModels.Look.GREAT_PIROGUE, Faction.ISLANDER))
	assert_object(model.find_child("chief", true, false)).is_not_null()
	var gestures: AnimationPlayer = model.find_child("AnimationPlayer", true, false)
	for gesture: StringName in gestures.get_animation_list():
		var moved: Array[String] = []
		var animation: Animation = gestures.get_animation(gesture)
		for track: int in animation.get_track_count():
			moved.append(str(animation.track_get_path(track)).get_file())
		assert_array(moved).contains(["chief", "chief_arm"])


func _check_painted(owner: Node, count: int) -> void:
	var drawings: Array[MultiMeshInstance3D] = _drawings_of(owner)
	assert_int(drawings.size()).is_equal(count)
	for drawing: MultiMeshInstance3D in drawings:
		assert_object(drawing.material_override).is_null()
		var mesh: Mesh = drawing.multimesh.mesh
		assert_int(mesh.get_surface_count()).is_equal(PARTS.size())
		for surface: int in PARTS.size():
			assert_object(mesh.surface_get_material(surface)).is_same(FactionModels.TOON[PARTS[surface]])


func _drawings_of(owner: Node) -> Array[MultiMeshInstance3D]:
	var drawings: Array[MultiMeshInstance3D] = []
	for child: Node in owner.find_children("*", "MultiMeshInstance3D", true, false):
		drawings.append(child)
	return drawings
