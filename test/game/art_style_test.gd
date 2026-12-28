extends GdUnitTestSuite
## Style cartoon : un choix propre à chaque joueur, gardé d'une partie à l'autre, qui ne change que le décor.


func after_test() -> void:
	ArtStyle.is_cartoon = false
	Vegetation.load_models()


func test_the_choice_survives_a_restart() -> void:
	var path: String = create_temp_dir("style") + "/display.cfg"
	ArtStyle.load_choice(path)
	assert_bool(ArtStyle.is_cartoon).is_false()
	ArtStyle.choose(true, path)
	ArtStyle.is_cartoon = false
	ArtStyle.load_choice(path)
	assert_bool(ArtStyle.is_cartoon).is_true()
	ArtStyle.choose(false, path)
	ArtStyle.load_choice(path)
	assert_bool(ArtStyle.is_cartoon).is_false()


func test_a_guest_picks_their_own_style_in_the_lobby() -> void:
	ArtStyle.is_cartoon = true
	var screen: LobbyScreen = auto_free((load("res://ui/lobby_screen.tscn") as PackedScene).instantiate())
	screen.setup(false, 2)
	add_child(screen)
	var box: CheckBox = screen.get_node("%Cartoon")
	assert_bool(box.button_pressed).is_true()
	assert_bool(box.disabled).is_false()
	assert_bool((screen.get_node("%Trial") as CheckBox).disabled).is_true()
	var chosen: Array[bool] = []
	screen.cartoon_changed.connect(func(is_cartoon: bool) -> void: chosen.append(is_cartoon))
	box.button_pressed = false
	assert_array(chosen).is_equal([false])


func test_every_plant_has_its_drawing() -> void:
	assert_array(CartoonPlants.create_meshes().keys()).contains_exactly_in_any_order(
		Vegetation.MODELS.keys() + CartoonPlants.WILD_CROPS.values()
	)


## Le pied touche le sol, et chaque dessin a sa propre case de la planche.
func test_drawings_stand_on_the_ground_in_their_own_cell() -> void:
	var meshes: Dictionary[StringName, Mesh] = CartoonPlants.create_meshes()
	var cells: Array[Rect2] = []
	for model: StringName in meshes:
		var arrays: Array = meshes[model].surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		assert_float(points[3].y).is_between(-0.2, 0.0)
		assert_float(points[0].y).is_greater(0.3)
		var places: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var cell := Rect2(places[0], places[2] - places[0])
		assert_bool(Rect2(0, 0, 1, 1).encloses(cell)).is_true()
		for other: Rect2 in cells:
			assert_bool(other.intersects(cell)).is_false()
		cells.append(cell)


func test_the_style_changes_the_plants_and_comes_back() -> void:
	assert_int(_triangles(&"palm")).is_greater(100)
	ArtStyle.is_cartoon = true
	Vegetation.load_models()
	assert_int(_triangles(&"palm")).is_equal(2)
	var drawn: MultiMeshInstance3D = auto_free(Vegetation.stand(&"palm", [Transform3D()]))
	assert_object(drawn.material_override).is_same(CartoonPlants.MATERIAL)
	assert_int(drawn.cast_shadow).is_equal(GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	ArtStyle.is_cartoon = false
	Vegetation.load_models()
	assert_int(_triangles(&"palm")).is_greater(100)


## Les repeints de tout l'écran sont la part la plus coûteuse de l'image.
func test_cartoon_keeps_only_the_ink_line() -> void:
	for is_cartoon: bool in [false, true]:
		ArtStyle.is_cartoon = is_cartoon
		var paint: PaintDisplay = auto_free(
			(load("res://game/paint/paint_display.tscn") as PackedScene).instantiate()
		)
		add_child(paint)
		assert_bool((paint.get_node("Ink") as Node3D).visible).is_true()
		for layer: String in ["Land", "Sea", "Plants"]:
			assert_bool((paint.get_node(layer) as Node3D).visible).is_equal(not is_cartoon)


## Le sol dessiné lit les mêmes images du paysage que l'autre.
func test_both_grounds_read_the_same_landscape() -> void:
	var names: Array = MapDisplay.CARTOON_GROUND.get_shader_uniform_list().map(
		func(uniform: Dictionary) -> String: return uniform["name"]
	)
	assert_array(names).contains(["noise", "moisture_map", "swamp_map", "marks", "map_area", "rock"])


func _triangles(model: StringName) -> int:
	Vegetation.load_models()
	var plants: MultiMeshInstance3D = Vegetation.stand(model, [Transform3D()])
	@warning_ignore("integer_division")
	var count: int = plants.multimesh.mesh.get_faces().size() / 3
	plants.free()
	return count
