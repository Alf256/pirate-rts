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


## Le champ d'un autre suit sa propre horloge, qui s'arrête la nuit.
func test_the_field_of_another_player_grows_only_by_day() -> void:
	var node: DepositNode = _open_field()
	node.show_workers(Faction.FRENCH)
	node.show_growth(-1.0)
	for _tick: int in 50:
		node._process(TICK)
	var share: float = node.field().cycle.share
	assert_float(share).is_greater(0.0)
	node.show_workers(Faction.FRENCH, true)
	for _tick: int in 50:
		node._process(TICK)
	assert_float(node.field().cycle.share).is_equal(share)


## Le champ du joueur suit la cargaison que préparent ses ouvriers.
func test_my_field_follows_the_countdown_of_my_food() -> void:
	var map := SeaMap.open_sea()
	map.deposits = [Deposit.create(Goods.FOOD, Vector2(0, 40))]
	var simulation := Simulation.new(MatchConfig.create(
		[Faction.FRENCH], [Vector2(0, -60)], 1000, map, [Vector2.ZERO]
	), TestBalance.endless_day())
	TestMaps.open_everything(simulation)
	var display: DepositDisplay = auto_free(DepositDisplay.new())
	add_child(display)
	display.show_deposits(map, func(_point: Vector2) -> float: return 0.0)
	var last: float = 0.0
	var harvests: int = 0
	for second: int in 600:
		simulation.advance(1.0)
		# Comme par le réseau.
		var view: PlayerView = PlayerView.from_dict(simulation.view_for(1).to_dict())
		display.show_view(view)
		var cart: FarmCart = view.farm_cart_for(view.own_ports()[0], Goods.FOOD)
		var node: DepositNode = display.node_for(map.deposits[0])
		assert_float(node.field().cycle.share).is_equal_approx(CropCycle.share_of(cart), 0.0001)
		if CropCycle.share_of(cart) < last:
			assert_float(last).is_greater(0.98)
			harvests += 1
		last = CropCycle.share_of(cart)
	assert_int(harvests).is_greater_equal(2)


## Terre nue, pousse, or, récolte : dans cet ordre, sans retour en arrière.
func test_the_crops_grow_then_ripen_then_fall() -> void:
	for is_wheat: bool in [true, false]:
		_check_the_season(is_wheat)


func _check_the_season(is_wheat: bool) -> void:
	var cycle := CropCycle.new()
	cycle.is_wheat = is_wheat
	assert_float(cycle.growth()).is_equal(0.0)
	var before := Vector3.ZERO
	for step: int in 100:
		cycle.share = step / 100.0
		var now := Vector3(cycle.growth(), cycle.gold() if is_wheat else 1.0, cycle.reaped())
		for axis: int in 3:
			assert_float(now[axis]).is_greater_equal(before[axis])
		if now.z > 0.0:
			assert_vector(Vector2(now.x, now.y)).is_equal(Vector2.ONE)
		before = now
	assert_float(before.z).is_equal(1.0)


## Deux récoltent, chacun sa moitié : à la fin, il ne reste pas un rang debout.
func test_two_of_them_reap_every_row_and_bring_it_home() -> void:
	for layout: int in CropHarvest.LAYOUTS.size():
		var halves: Array[CropHarvest] = CropHarvest.halves(layout)
		assert_int(halves.size()).is_equal(FieldWork.REAPERS)
		assert_int(halves[0].pass_count() + halves[1].pass_count()).is_equal(
			CropHarvest.create(layout).pass_count()
		)
	var node: DepositNode = _open_field()
	node.show_workers(Faction.FRENCH)
	var crew: LabourersNode = node.workers()
	for hand: FieldHand in crew._hands:
		assert_bool(hand.is_reaping()).is_false()
	var reapers: int = 0
	for step: int in 300:
		node.show_growth(lerpf(0.4, 0.9, step / 300.0))
		node._process(0.25)
		crew._process(0.25)
		var now: int = crew._hands.filter(func(hand: FieldHand) -> bool: return hand.is_reaping()).size()
		reapers = maxi(reapers, now)
		if node.reaped() > 0.2:
			for index: int in FieldWork.REAPERS:
				var hand: FieldHand = crew._hands[index]
				var half: CropHarvest = node.field().halves[index]
				assert_float(hand.place().distance_to(node.field().at(half.stand))).is_less(2.6)
	assert_int(reapers).is_equal(FieldWork.REAPERS)
	node.show_growth(0.99)
	node._process(0.25)
	crew._process(0.25)
	for hand: FieldHand in crew._hands:
		assert_bool(hand.is_reaping()).is_false()


## De tout près, la caméra ne montre qu'un bout du champ : il vit quand même.
func test_a_field_seen_from_close_up_still_lives() -> void:
	var node: DepositNode = _open_field()
	var camera: Camera3D = auto_free(Camera3D.new())
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.0
	camera.current = true
	for spot: Array in [[Vector2(4.5, 0.0), true], [Vector2(60.0, 0.0), false]]:
		var place: Vector3 = node.field().on_ground(node.field().at(spot[0] as Vector2))
		camera.look_at_from_position(place + Vector3(0, 20, 20), place)
		node.field().show()
		assert_bool(node.field().is_seen()).is_equal(spot[1] as bool)


func _open_field() -> DepositNode:
	var map := SeaMap.open_sea()
	map.deposits = [Deposit.create(Goods.FOOD, Vector2(30, 0))]
	var display: DepositDisplay = auto_free(DepositDisplay.new())
	add_child(display)
	display.show_deposits(map, func(_point: Vector2) -> float: return 0.0)
	var node: DepositNode = display.node_for(map.deposits[0])
	node.show_state(DepositNode.OPENED)
	return node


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
