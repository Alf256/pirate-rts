extends GdUnitTestSuite
## Vérifie l'affichage des gisements.

const LAND: PackedVector2Array = [
	Vector2(-80, -80), Vector2(80, -80), Vector2(80, 80), Vector2(-80, 80),
]


func test_every_goods_has_its_own_look_and_name() -> void:
	var names: Array[String] = []
	for goods: int in Goods.ALL:
		assert_object(DepositNode.MODELS[goods]).is_not_null()
		assert_int(DepositNode.MODELS.values().count(DepositNode.MODELS[goods])).is_equal(1)
		assert_array(names).not_contains([GoodsNames.NAMES[goods]])
		names.append(GoodsNames.NAMES[goods])


func test_only_the_selected_port_shows_its_deposits() -> void:
	var reach: float = Balance.new().harvest_range
	var near := Deposit.create(Goods.WOOD, Vector2(reach - 1.0, 0))
	var far := Deposit.create(Goods.GOLD, Vector2(reach + 1.0, 0))
	var map := SeaMap.open_sea()
	map.deposits = [near, far]
	var view: PlayerView = Simulation.new(
		MatchConfig.create([Faction.FRENCH], [Vector2.ZERO], 1000, map)
	).view_for(1)
	var display: DepositDisplay = auto_free(DepositDisplay.new())
	add_child(display)
	display.show_deposits(map, func(_point: Vector2) -> float: return 0.0)
	display.show_view(view)
	assert_bool(_is_marked(display, near)).is_false()
	display.show_selected(view.own_ports()[0].id)
	assert_bool(_is_marked(display, near)).is_true()
	assert_bool(_is_marked(display, far)).is_false()
	display.show_selected(0)
	assert_bool(_is_marked(display, near)).is_false()


func test_the_ground_is_flat_and_clear_around_a_deposit() -> void:
	var deposit := Vector2(20, 10)
	var island := IslandMesh.new(LAND, 1, ShoreMap.new(Rect2(-200, -200, 400, 400)), [deposit])
	var level: float = island.height_at(deposit)
	assert_float(level).is_between(1.0, IslandMesh.MAX_TERRACE_HEIGHT)
	for angle: float in [0.0, 1.5, 3.0, 4.5]:
		assert_float(island.height_at(deposit + Vector2.from_angle(angle) * 4.0)).is_equal_approx(
			level, 0.1
		)
	var vegetation: Vegetation = auto_free(Vegetation.new())
	vegetation.grow(island, {deposit: Vegetation.DEPOSIT_CLEARING}, 1)
	for plants: MultiMeshInstance3D in vegetation.get_children():
		for index: int in plants.multimesh.instance_count:
			var place: Vector3 = plants.multimesh.get_instance_transform(index).origin
			assert_float(Vector2(place.x, place.z).distance_to(deposit)).is_greater_equal(
				Vegetation.DEPOSIT_CLEARING - 0.01
			)


func _is_marked(display: DepositDisplay, deposit: Deposit) -> bool:
	return (display.node_for(deposit).get_node("Label") as Label3D).visible
