extends GdUnitTestSuite
## Le chantier d'une extension monte par étapes à sa place, comme celui d'un bâtiment.

const FACTIONS: Array[int] = [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]
## Avancement au milieu de chaque stade.
const PROGRESS: Array[float] = [0.1, 0.3, 0.6, 0.9]
const SAWMILL_PLACE: Vector2 = Vector2(20, 5)


func test_every_extension_changes_at_each_of_the_four_stages() -> void:
	for faction: int in FACTIONS:
		for kind: Array in [
			[FarmExtension.MILL, Goods.FOOD, Building.NONE],
			[FarmExtension.INDIGO_WORKS, Goods.STONE, Building.NONE],
			[FarmExtension.BAKERY, Goods.FOOD, Building.NONE],
			[FarmExtension.WATER_SAW, Goods.WOOD, Building.SAWMILL],
			[FarmExtension.NURSERY, Goods.WOOD, Building.SAWMILL],
			[FarmExtension.RESERVE, Goods.FOOD, Building.NONE],
			[FarmExtension.RESERVE, Goods.STONE, Building.NONE],
			[FarmExtension.RESERVE, Goods.WOOD, Building.SAWMILL],
			[FarmExtension.RESERVE, Goods.FOOD, Building.FISHING_HUT],
		]:
			var model: Node3D = auto_free(
				ExtensionSites.create(kind[0], faction, kind[1], kind[2])
			)
			var seen: Array[Array] = []
			for stage: int in range(1, ConstructionStage.COUNT + 1):
				ConstructionStage.show_layers(model, stage)
				seen.append(_shown_layers(model))
				assert_array(seen[-1]).is_not_empty()
				assert_int(seen.count(seen[-1])).is_equal(1)


func test_a_mill_and_a_granary_rise_in_the_yard_of_a_field() -> void:
	var map: SeaMap = CaribbeanMap.create()
	var state: Match = _new_match(map)
	var port: Port = state.ports_of(1)[0]
	port.opened.append(Goods.FOOD)
	var field: Deposit = map.deposit_for(port.position, state.balance.harvest_range, Goods.FOOD)
	var display: DepositDisplay = _deposits(map)
	display.show_view(PlayerView.capture(state, 1))
	var node: DepositNode = display.node_for(field)
	var narrow: PackedScene = node._fence_scene
	for extension: int in [FarmExtension.RESERVE, FarmExtension.MILL]:
		var is_mill: bool = extension == FarmExtension.MILL
		var site: Worksite = _start(
			state, port, extension, map.mill_place(field) if is_mill else map.farmhouse_place(field)
		)
		site.goods = Goods.FOOD
		var seen: Array[Array] = []
		for progress: float in PROGRESS:
			site.work_done = site.work_time * progress
			display.show_view(PlayerView.capture(state, 1))
			seen.append(_shown_layers(_farm_site(node, is_mill)))
			assert_int(seen.count(seen[-1])).is_equal(1)
			# Un joueur revenu en cours de partie voit le même stade.
			var late: DepositDisplay = _deposits(map)
			late.show_view(PlayerView.capture(state, 1))
			assert_array(_shown_layers(_farm_site(late.node_for(field), is_mill))).is_equal(seen[-1])
			late.free()
		# La clôture s'agrandit dès le début des travaux du moulin.
		assert_bool(node._fence_scene == narrow).is_equal(not is_mill)
		state.worksites.erase(site.id)
		if is_mill:
			port.mill_level = 1
		else:
			port.reserve_levels[Goods.FOOD] = 1
		display.show_view(PlayerView.capture(state, 1))
		assert_object(_farm_site(node, is_mill)).is_null()
	assert_int(node.mill().level()).is_equal(1)


func test_works_that_stop_leave_no_mill_behind() -> void:
	var map: SeaMap = CaribbeanMap.create()
	var state: Match = _new_match(map)
	var port: Port = state.ports_of(1)[0]
	port.opened.append(Goods.FOOD)
	var field: Deposit = map.deposit_for(port.position, state.balance.harvest_range, Goods.FOOD)
	var display: DepositDisplay = _deposits(map)
	var site: Worksite = _start(state, port, FarmExtension.MILL, map.mill_place(field))
	site.goods = Goods.FOOD
	display.show_view(PlayerView.capture(state, 1))
	assert_object(display.node_for(field).mill()).is_not_null()
	state.worksites.erase(site.id)
	display.show_view(PlayerView.capture(state, 1))
	assert_object(display.node_for(field).mill()).is_null()


func test_the_extensions_of_a_sawmill_rise_in_its_wider_fence() -> void:
	for extension: int in [
		FarmExtension.WATER_SAW, FarmExtension.NURSERY, FarmExtension.RESERVE
	]:
		var state: Match = _new_match(SeaMap.open_sea())
		var port: Port = state.ports_of(1)[0]
		port.add_building(Building.SAWMILL, SAWMILL_PLACE)
		var display: PortDisplay = auto_free(PortDisplay.new())
		add_child(display)
		display.setup(SeaMap.open_sea(), func(_point: Vector2) -> float: return 0.0)
		var site: Worksite = _start(state, port, extension, SAWMILL_PLACE)
		# Un ennemi qui voit la scierie voit aussi monter le chantier.
		state.add_ship(2, SAWMILL_PLACE + Vector2(10, 0))
		var seen: Array[Array] = []
		for progress: float in PROGRESS:
			site.work_done = site.work_time * progress
			display.show_view(PlayerView.capture(state, 2))
			seen.append(_shown_layers(display.node_for(port.id).worksite_model(site.id)))
			assert_int(seen.count(seen[-1])).is_equal(1)
		var sawmill: Node3D = display.node_for(port.id).building_model(Building.SAWMILL)
		var fence: String = {
			FarmExtension.WATER_SAW: "Fence2", FarmExtension.NURSERY: "Fence3",
		}.get(extension, "Fence1")
		assert_bool(sawmill.has_node(fence)).is_true()
		state.worksites.erase(site.id)
		_level_up(port, extension)
		display.show_view(PlayerView.capture(state, 2))
		assert_bool(display.node_for(port.id).has_worksite(site.id)).is_false()
		assert_bool(sawmill.has_node(fence)).is_true()


## Améliorer une extension bâtie ne la remet pas en chantier.
func test_an_improved_extension_keeps_its_model() -> void:
	var state: Match = _new_match(SeaMap.open_sea())
	var port: Port = state.ports_of(1)[0]
	port.add_building(Building.SAWMILL, SAWMILL_PLACE)
	_level_up(port, FarmExtension.WATER_SAW)
	var display: PortDisplay = auto_free(PortDisplay.new())
	add_child(display)
	display.setup(SeaMap.open_sea(), func(_point: Vector2) -> float: return 0.0)
	display.show_view(PlayerView.capture(state, 1))
	var sawmill: Node3D = display.node_for(port.id).building_model(Building.SAWMILL)
	var site: Worksite = _start(state, port, FarmExtension.WATER_SAW, SAWMILL_PLACE)
	site.work_done = site.work_time * PROGRESS[-1]
	display.show_view(PlayerView.capture(state, 1))
	assert_object(display.node_for(port.id).building_model(Building.SAWMILL)).is_same(sawmill)
	# Des échafaudages l'entourent, sans murs ni toit de chantier.
	var works: Node3D = display.node_for(port.id).worksite_model(site.id)
	assert_array(works.find_children("stage_3*", "Node3D", true, false)).is_empty()
	assert_array(works.find_children("stage_4*", "Node3D", true, false)).is_empty()


func _new_match(map: SeaMap) -> Match:
	var state := Match.new(Balance.new(), 1000, map)
	state.add_player(1, Faction.FRENCH)
	state.add_player(2, Faction.PIRATE)
	state.add_port(1, Vector2.ZERO if map.start_ports.is_empty() else map.start_ports[0])
	return state


func _start(state: Match, port: Port, extension: int, place: Vector2) -> Worksite:
	var site: Worksite = TestMaps.start_works(state, port, Worksite.Kind.EXTENSION, place)
	site.extension = extension
	return site


func _level_up(port: Port, extension: int) -> void:
	match extension:
		FarmExtension.WATER_SAW:
			port.building_saws[0] = 1
		FarmExtension.NURSERY:
			port.building_nurseries[0] = 1
		_:
			port.building_reserves[0] = 1


func _deposits(map: SeaMap) -> DepositDisplay:
	var display: DepositDisplay = auto_free(DepositDisplay.new())
	add_child(display)
	display.show_deposits(map, map.height_at)
	return display


func _farm_site(node: DepositNode, is_mill: bool) -> Node3D:
	return node.mill().site() if is_mill else node.house().reserve_site()


func _shown_layers(model: Node3D) -> Array:
	return model.find_children("stage_*", "Node3D", true, false).filter(
		func(layer: Node3D) -> bool: return layer.visible
	).map(func(layer: Node3D) -> String: return layer.name)
