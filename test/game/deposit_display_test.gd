extends GdUnitTestSuite
## Vérifie l'affichage des gisements.

const LAND: PackedVector2Array = [
	Vector2(-80, -80), Vector2(80, -80), Vector2(80, 80), Vector2(-80, 80),
]


func test_every_goods_has_its_own_look_and_name() -> void:
	var names: Array[String] = []
	var looks: Array[PackedScene] = []
	looks.append_array(DepositNode.WILD_MODELS.values())
	looks.append_array(_opened_models())
	assert_array(DepositNode.WILD_MODELS.keys()).is_equal(DepositLayouts.MODELS.keys())
	assert_array(DepositNode.WILD_MODELS.keys()).not_contains([Goods.WOOD])
	for goods: int in DepositNode.WILD_MODELS:
		assert_int(looks.count(DepositNode.WILD_MODELS[goods])).is_equal(1)
		for look: PackedScene in DepositLayouts.MODELS[goods]:
			assert_int(looks.count(look)).is_equal(1)
		assert_array(names).not_contains([GoodsNames.NAMES[goods]])
		names.append(GoodsNames.NAMES[goods])


## Une allure pour chacun : un modèle, ou un champ de dessins. Toujours moins à dessiner.
func test_cartoon_deposits_replace_the_wild_ones() -> void:
	for goods: int in DepositNode.WILD_MODELS:
		var is_drawn: bool = CartoonPlants.WILD_CROPS.has(goods)
		assert_bool(DepositNode.CARTOON_WILD_MODELS.has(goods)).is_not_equal(is_drawn)
		ArtStyle.is_cartoon = true
		var node: DepositNode = auto_free(DepositDisplay.DEPOSIT_SCENE.instantiate())
		add_child(node)
		node.show_deposit(Deposit.create(goods, Vector2.ZERO))
		ArtStyle.is_cartoon = false
		var body: Node = node.get_node("Body").get_child(0)
		if not is_drawn:
			var model: PackedScene = DepositNode.CARTOON_WILD_MODELS[goods]
			assert_str(body.scene_file_path).is_equal(model.resource_path)
			assert_int(_triangles(model)).is_less(_triangles(DepositNode.WILD_MODELS[goods]))
			continue
		var plants: MultiMesh = (body as MultiMeshInstance3D).multimesh
		assert_int(plants.instance_count).is_between(15, 40)
		for index: int in plants.instance_count:
			var place: Vector3 = plants.get_instance_transform(index).origin * ModelScale.DEPOSIT
			assert_float(place.length()).is_less(DepositNode.RING_RADIUS)


func _triangles(scene: PackedScene) -> int:
	var model: Node = scene.instantiate()
	var total: int = 0
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		@warning_ignore("integer_division")
		total += part.mesh.get_faces().size() / 3
	model.free()
	return total


## Le vrai sol cache le socle d'herbe des modèles, sur toute son étendue.
func test_every_model_fits_the_flat_ground_and_hides_its_base() -> void:
	var models: Array[PackedScene] = [DepositNode.WORKSITE_MODEL]
	models.append_array(DepositNode.WILD_MODELS.values())
	models.append_array(DepositNode.CARTOON_WILD_MODELS.values())
	models.append_array(_opened_models())
	# Un champ pousse dans le sol de l'île : il n'a pas de socle.
	var fields: Array[PackedScene] = []
	for goods: int in Forest.FIELDS:
		fields.append(DepositNode.WILD_MODELS[goods])
		fields.append_array(DepositLayouts.MODELS[goods])
	for scene: PackedScene in models:
		var model: Node3D = auto_free(scene.instantiate())
		var box := AABB()
		for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			box = box.merge(part.get_aabb())
		var half := Vector2(box.size.x, box.size.z) / 2.0 * ModelScale.DEPOSIT
		assert_float(half.length()).is_less(Relief.TERRACE_RADIUS)
		assert_float(maxf(half.x, half.y)).is_less(DepositNode.RING_RADIUS)
		assert_float(box.position.y).is_less(0.0 if scene in fields else -DepositNode.SINK)


func test_only_the_selected_port_shows_its_deposits() -> void:
	var reach: float = Balance.new().harvest_range
	var near := Deposit.create(Goods.FOOD, Vector2(reach - 1.0, 0))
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


func test_no_text_covers_the_map_around_a_selected_port() -> void:
	var node: DepositNode = auto_free(DepositDisplay.DEPOSIT_SCENE.instantiate())
	add_child(node)
	node.show_deposit(Deposit.create(Goods.STONE, Vector2.ZERO))
	node.show_in_range(true)
	assert_array(node.find_children("*", "Label3D", true, false)).is_empty()


func test_a_deposit_is_wild_then_a_worksite_then_built() -> void:
	var balance: Balance = TestBalance.free_wood()
	var field := Deposit.create(Goods.FOOD, Vector2(balance.harvest_range - 1.0, 0))
	var map := SeaMap.open_sea()
	map.deposits = [field]
	var simulation := Simulation.new(
		MatchConfig.create([Faction.FRENCH], [Vector2.ZERO], 1000, map), balance
	)
	var display: DepositDisplay = auto_free(DepositDisplay.new())
	add_child(display)
	display.show_deposits(map, func(_point: Vector2) -> float: return 0.0)
	display.show_view(simulation.view_for(1))
	assert_int(display.node_for(field).state()).is_equal(DepositNode.WILD)
	var port_id: int = simulation.view_for(1).own_ports()[0].id
	assert_str(simulation.submit(1, OpeningSystem.open_order(port_id, Goods.FOOD))).is_empty()
	display.show_view(simulation.view_for(1))
	assert_int(display.node_for(field).state()).is_equal(DepositNode.WORKSITE)
	while simulation.view_for(1).own_ports()[0].opened.is_empty():
		simulation.advance(1.0)
	display.show_view(simulation.view_for(1))
	assert_int(display.node_for(field).state()).is_equal(DepositNode.OPENED)


## Au centre d'une exploitation, les plants et la roche cacheraient les ouvriers.
func test_workers_stand_at_the_edge_of_each_exploitation() -> void:
	var map := SeaMap.open_sea()
	var goods_with_deposit: Array = DepositLayouts.MODELS.keys()
	for index: int in goods_with_deposit.size():
		map.deposits.append(Deposit.create(goods_with_deposit[index] as int, Vector2(index * 50, 0)))
	var display: DepositDisplay = auto_free(DepositDisplay.new())
	add_child(display)
	display.show_deposits(map, func(_point: Vector2) -> float: return 0.0)
	for deposit: Deposit in map.deposits:
		var node: DepositNode = display.node_for(deposit)
		assert_object(node.workers()).is_null()
		node.show_state(DepositNode.OPENED)
		node.show_workers(Faction.FRENCH)
		var place: Vector2 = MapSpace.to_map(node.workers().global_position)
		assert_float(place.distance_to(deposit.position)).is_between(2.5, 7.0)


func test_the_ground_is_flat_and_clear_around_a_deposit() -> void:
	var deposit := Vector2(20, 10)
	var map := SeaMap.new()
	map.bounds = Rect2(-200, -200, 400, 400)
	map.islands = [LAND]
	map.deposits = [Deposit.create(Goods.FOOD, deposit)]
	var island: Relief = map.reliefs()[0]
	var level: float = island.height_at(deposit)
	assert_float(level).is_between(1.0, Relief.MAX_TERRACE_HEIGHT)
	for angle: float in [0.0, 1.5, 3.0, 4.5]:
		assert_float(island.height_at(deposit + Vector2.from_angle(angle) * 4.0)).is_equal_approx(
			level, 0.1
		)
	assert_array(Array(map.forest().near(deposit, Forest.DEPOSIT_CLEARING))).is_empty()
	assert_array(Array(map.forest().near(deposit, 30.0))).is_not_empty()


func _is_marked(display: DepositDisplay, deposit: Deposit) -> bool:
	return (display.node_for(deposit).get_node("Ring") as Node3D).visible


func _opened_models() -> Array[PackedScene]:
	var models: Array[PackedScene] = []
	for layouts: Array in DepositLayouts.MODELS.values():
		models.append_array(layouts)
	return models
