extends GdUnitTestSuite
## Des matériaux, puis des échafaudages, autour de ce que l'on améliore.

const FACTIONS: Array[int] = [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]
const PLACE: Vector2 = Vector2(20, 5)


func test_every_building_gets_scaffolds_on_its_four_sides() -> void:
	for faction: int in FactionModels.PORTS:
		for building: int in Building.of_faction(faction) + [Building.TAVERN]:
			var works: Node3D = auto_free(UpgradeWorks.of_building(building, faction))
			ConstructionStage.show_layers(works, 1)
			var early: Array = _shown_layers(works)
			ConstructionStage.show_layers(works, 2)
			assert_int(_shown_layers(works).size()).override_failure_message(
				"Bâtiment %d, camp %d" % [building, faction]
			).is_greater(early.size())
			# Ni ses murs ni son toit : il a déjà les siens.
			for layer: String in works.find_children("stage_*", "Node3D", true, false).map(
				func(node: Node) -> String: return node.name
			):
				assert_bool(layer.begins_with("stage_3") or layer.begins_with("stage_4")).is_false()
			assert_array(works.find_children("*_back", "Node3D", true, false)).is_not_empty()


func test_a_building_the_port_and_an_extension_show_their_works() -> void:
	for faction: int in FACTIONS:
		var state := Match.new(Balance.new(), 1000)
		state.add_player(1, faction)
		state.add_player(2, Faction.PIRATE)
		var port: Port = state.add_port(1, Vector2.ZERO)
		port.add_building(Building.SAWMILL, PLACE)
		port.building_saws[0] = 2
		port.building_reserves[0] = 2
		port.building_nurseries[0] = 2
		# Un ennemi qui voit le port voit aussi les travaux.
		state.add_ship(2, Vector2(12, 0))
		for works: Array in [
			[port.position, FarmExtension.NONE], [PLACE, FarmExtension.NONE],
			[PLACE, FarmExtension.WATER_SAW], [PLACE, FarmExtension.RESERVE],
			[PLACE, FarmExtension.NURSERY],
		]:
			var kind: Worksite.Kind = (
				Worksite.Kind.UPGRADE if works[1] == FarmExtension.NONE else Worksite.Kind.EXTENSION
			)
			var site: Worksite = TestMaps.start_works(state, port, kind, works[0])
			site.extension = works[1]
			var display: PortDisplay = auto_free(PortDisplay.new())
			add_child(display)
			display.setup(SeaMap.open_sea(), func(_point: Vector2) -> float: return 0.0)
			display.show_view(PlayerView.capture(state, 2))
			var early: Array = _shown_layers(display.node_for(port.id).worksite_model(site.id))
			assert_array(early).is_not_empty()
			site.work_done = site.work_time * 0.6
			display.show_view(PlayerView.capture(state, 2))
			var late: Array = _shown_layers(display.node_for(port.id).worksite_model(site.id))
			# Une pépinière n'a pas de mur : elle n'a que ses matériaux.
			assert_bool(late.size() > early.size()).is_equal(works[1] != FarmExtension.NURSERY)
			state.worksites.erase(site.id)
			display.show_view(PlayerView.capture(state, 2))
			assert_bool(display.node_for(port.id).has_worksite(site.id)).is_false()
			display.free()


func test_a_farm_shows_the_works_of_its_house_mill_and_granary() -> void:
	var map: SeaMap = CaribbeanMap.create()
	var state := Match.new(Balance.new(), 1000, map)
	state.add_player(1, Faction.FRENCH)
	var port: Port = state.add_port(1, map.start_ports[0])
	port.opened.append(Goods.FOOD)
	var field: Deposit = map.deposit_for(port.position, state.balance.harvest_range, Goods.FOOD)
	var display: DepositDisplay = auto_free(DepositDisplay.new())
	add_child(display)
	display.show_deposits(map, map.height_at)
	var node: DepositNode = display.node_for(field)
	for level: int in range(1, Balance.MAX_LEVEL):
		port.opened_levels[Goods.FOOD] = level
		port.mill_level = level
		port.reserve_levels[Goods.FOOD] = level
		for extension: int in [FarmExtension.NONE, FarmExtension.MILL, FarmExtension.RESERVE]:
			var is_mill: bool = extension == FarmExtension.MILL
			var site: Worksite = TestMaps.start_works(
				state, port,
				Worksite.Kind.EXTENSION if extension != FarmExtension.NONE else Worksite.Kind.UPGRADE,
				map.mill_place(field) if is_mill else map.farmhouse_place(field)
			)
			site.goods = Goods.FOOD
			site.extension = extension
			site.work_done = site.work_time * 0.6
			display.show_view(PlayerView.capture(state, 1))
			var works: Node3D = node.mill().works() if is_mill else node.house().works()
			assert_int(_shown_layers(works).size()).is_equal(2)
			assert_object(node.house().works() if is_mill else node.mill().works()).is_null()
			state.worksites.erase(site.id)
			display.show_view(PlayerView.capture(state, 1))
			assert_object(node.mill().works()).is_null()
			assert_object(node.house().works()).is_null()


func _shown_layers(model: Node3D) -> Array:
	return model.find_children("stage_*", "Node3D", true, false).filter(
		func(layer: Node3D) -> bool: return layer.visible
	).map(func(layer: Node3D) -> String: return layer.name)
