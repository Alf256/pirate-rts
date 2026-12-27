extends GdUnitTestSuite
## Les ouvriers d'un champ avancent dans les rangs, et les plants coupés repoussent.

const TICK: float = 0.1


func test_the_workers_walk_along_every_row_and_start_again() -> void:
	for layout: int in CropHarvest.LAYOUTS.size():
		var harvest: CropHarvest = CropHarvest.create(layout)
		var passes: Dictionary[int, bool] = {}
		var laps: int = 0
		for _tick: int in int(CropHarvest.LAP * 3.0 / TICK):
			var before: float = harvest.reaped
			harvest.advance(TICK)
			laps += int(harvest.reaped < before)
			# Ils restent dans la clôture.
			assert_float(absf(harvest.stand.x)).is_less(FarmGate.FENCE.x)
			assert_float(absf(harvest.stand.y)).is_less(FarmGate.FENCE.y)
			passes[int(harvest._progress(harvest.reaped).x)] = true
		assert_int(passes.size()).is_equal(harvest.pass_count())
		assert_int(laps).is_between(1, 2)


## Ils coupent ce qui est devant eux, pas ce qu'ils ont déjà dépassé.
func test_the_plants_are_cut_just_in_front_of_the_workers() -> void:
	for layout: int in CropHarvest.LAYOUTS.size():
		var harvest: CropHarvest = CropHarvest.create(layout)
		var cuts: int = 0
		for _tick: int in 1500:
			harvest.advance(TICK)
			var gap: Vector2 = harvest.edge() - harvest.stand
			# Pendant qu'ils changent de rang, personne ne coupe.
			if absf(gap.cross(harvest.heading())) < 0.01:
				assert_float(gap.dot(harvest.heading())).is_between(0.0, 2.2)
				cuts += 1
		assert_int(cuts).is_greater(1000)


func test_a_field_is_reaped_only_by_day() -> void:
	var map := SeaMap.open_sea()
	map.deposits = [Deposit.create(Goods.FOOD, Vector2(30, 0))]
	var display: DepositDisplay = auto_free(DepositDisplay.new())
	add_child(display)
	display.show_deposits(map, func(_point: Vector2) -> float: return 0.0)
	var node: DepositNode = display.node_for(map.deposits[0])
	node.show_state(DepositNode.OPENED)
	node.show_workers(Faction.FRENCH)
	assert_bool(node.is_processing()).is_true()
	for _tick: int in 50:
		node._process(TICK)
	assert_float(node.reaped()).is_greater(0.0)
	assert_float(
		node._plants.get_instance_shader_parameter(&"reaped") as float
	).is_equal_approx(node.reaped(), 0.0001)
	node.show_workers(Faction.FRENCH, true)
	assert_bool(node.is_processing()).is_false()


## Le jeu ouvre la clôture là où la route arrive.
func test_the_fence_opens_where_the_road_ends() -> void:
	var map := SeaMap.open_sea()
	map.deposits = [Deposit.create(Goods.FOOD, Vector2(0, 40))]
	var simulation := Simulation.new(
		MatchConfig.create([Faction.FRENCH], [Vector2(0, -60)], 1000, map, [Vector2.ZERO])
	)
	TestMaps.open_everything(simulation)
	simulation.advance(0.2)
	var display: DepositDisplay = auto_free(DepositDisplay.new())
	add_child(display)
	display.show_deposits(map, func(_point: Vector2) -> float: return 0.0)
	display.show_view(simulation.view_for(1))
	var node: DepositNode = display.node_for(map.deposits[0])
	var opening: Vector3 = (node.get_node("Body") as Node3D).global_transform.orthonormalized() * (
		MapSpace.to_scene(FarmGate.OPENING + Vector2.DOWN * FarmGate.ROOM)
	)
	var road: PackedVector2Array = simulation.view_for(1).own_ports()[0].roads[0]
	assert_float(MapSpace.to_map(opening).distance_to(road[-1])).is_less(0.1)
