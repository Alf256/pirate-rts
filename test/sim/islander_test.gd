extends GdUnitTestSuite
## Le camp des Indigènes : ce qu'il bâtit, récolte et paie, et ce qu'il ne fait pas.

const PORTS: Array[Vector2] = [Vector2(0, -300), Vector2(600, -300)]
const ISLANDER_ID: int = 1
const FRENCH_ID: int = 2

var _balance: Balance
var _simulation: Simulation


func before_test() -> void:
	_balance = Balance.new()
	var ships: Array[Vector2] = []
	for port: Vector2 in PORTS:
		ships.append(port + Vector2(60, 0))
	var goods: Array[int] = [Goods.WOOD, Goods.FOOD, Goods.STONE, Goods.FURS, Goods.GOLD]
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.ISLANDER, Faction.FRENCH], ships, 5000,
		TestMaps.open_sea_with(goods, PORTS), PORTS
	), _balance)


func test_a_village_builds_no_fort_no_shipyard_and_no_workshop() -> void:
	assert_array(Building.of_player(_balance, ISLANDER_ID, Faction.ISLANDER)).contains_exactly_in_any_order(
		[Building.WAREHOUSE, Building.SAWMILL, Building.FISHING_HUT]
	)
	_fill(_port(ISLANDER_ID))
	for building: int in [Building.TOWER, Building.FORT, Building.SHIPYARD, Building.DISTILLERY]:
		assert_str(_simulation.submit(ISLANDER_ID, BuildingSystem.build_order(
			_port(ISLANDER_ID).id, building, TestMaps.building_place(PORTS[0], 5)
		))).is_equal("Un autre camp est seul à construire ce bâtiment")


func test_islanders_harvest_their_island_and_steal_the_rest() -> void:
	for goods: int in [Goods.WOOD, Goods.FOOD, Goods.STONE]:
		assert_bool(Goods.can_harvest(Faction.ISLANDER, goods)).is_true()
	for goods: int in [Goods.FURS, Goods.GOLD, Goods.SPICES, Goods.RUM, Goods.CLOTH, Goods.GUNPOWDER, Goods.INDIGO]:
		assert_bool(Goods.can_obtain(Faction.ISLANDER, goods)).is_false()


func test_a_village_can_pay_every_level() -> void:
	for level: int in range(1, Balance.MAX_LEVEL):
		var price: Dictionary[int, int] = _balance.upgrade_price(
			Building.NONE, level, Faction.ISLANDER
		)
		assert_dict(price).is_not_empty()
		for goods: int in price:
			assert_bool(Goods.can_obtain(Faction.ISLANDER, goods)).is_true()


func test_the_last_levels_are_paid_in_happiness() -> void:
	for building: int in [Building.NONE, Building.WAREHOUSE]:
		assert_array(range(1, Balance.MAX_LEVEL).map(func(level: int) -> int:
			return _balance.upgrade_price(building, level, Faction.ISLANDER).get(Goods.HAPPINESS, 0)
		)).contains_exactly([0, 0, 10, 20])
	assert_dict(_balance.upgrade_price(Building.NONE, 4, Faction.FRENCH)).is_equal(
		_balance.upgrade_cost(Building.NONE, 4)
	)
	var village: Port = _port(ISLANDER_ID)
	village.level = 3
	_fill(village)
	var happiness: Happiness = _simulation._state.players[ISLANDER_ID].happiness
	happiness.points = 9
	var order: Order = UpgradeSystem.port_order(village.id)
	assert_str(_simulation.submit(ISLANDER_ID, order)).is_equal("Il manque 1 bonheur")
	happiness.points = 10
	assert_str(_simulation.submit(ISLANDER_ID, order)).is_empty()
	assert_int(happiness.points).is_equal(0)


func test_islanders_do_not_trade_with_europe() -> void:
	assert_bool(Faction.is_merchant(Faction.ISLANDER)).is_false()
	for goods: int in Goods.EXPORTED:
		assert_int(_port(ISLANDER_ID).stock_of(goods)).is_equal(0)


func test_a_village_never_gets_a_quay_gun_but_keeps_those_it_takes() -> void:
	var village: Port = _port(ISLANDER_ID)
	village.level = Balance.MAX_LEVEL
	assert_dict(village.batteries(_balance)).is_empty()
	var fort: Port = _port(FRENCH_ID)
	fort.level = Balance.MAX_LEVEL
	fort.add_building(Building.FORT, fort.position)
	assert_dict(fort.batteries(_balance)).contains_keys([Building.NONE, Building.FORT])
	fort.owner_id = ISLANDER_ID
	assert_array(fort.batteries(_balance).keys()).contains_exactly([Building.FORT])


func test_no_quest_asks_islanders_the_impossible() -> void:
	for kind: QuestKind in _balance.quests:
		assert_array(kind.factions).not_contains([Faction.ISLANDER])


func test_colonies_and_ships_have_names_of_their_own() -> void:
	for names: Dictionary in [PortNames.BY_FACTION, ShipNames.BY_FACTION]:
		for faction: int in names:
			if faction != Faction.ISLANDER:
				for name: String in names[Faction.ISLANDER]:
					assert_array(names[faction]).not_contains([name])


func test_a_long_match_runs_with_islanders() -> void:
	for step: int in 60:
		_simulation.advance(30.0)
	assert_bool(_simulation.view_for(ISLANDER_ID).own_ports().is_empty()).is_false()


func _port(player_id: int) -> Port:
	return _simulation._state.ports_of(player_id)[0]


func _fill(port: Port) -> void:
	for goods: int in Goods.ALL:
		port.stockpile[goods] = 20


func test_exploitations_never_improve() -> void:
	var village: Port = _port(ISLANDER_ID)
	village.opened = [Goods.FOOD]
	village.add_building(Building.SAWMILL, PORTS[0] + Vector2(30, 0))
	_fill(village)
	for type: StringName in FarmExtensionSystem.EXTENSIONS:
		var extension: int = FarmExtensionSystem.EXTENSIONS[type]
		assert_bool(FarmExtension.is_known_by(Faction.ISLANDER, extension)).is_false()
	for order: Order in [
		FarmExtensionSystem.farm_order(FarmExtensionSystem.EXTEND_MILL, village.id, Goods.FOOD),
		FarmExtensionSystem.farm_order(FarmExtensionSystem.EXTEND_RESERVE, village.id, Goods.FOOD),
		FarmExtensionSystem.building_order(
			FarmExtensionSystem.EXTEND_SAW, village.id, village.building_places[0]
		),
		UpgradeSystem.exploitation_order(village.id, Goods.FOOD),
		UpgradeSystem.building_order(village.id, village.building_places[0]),
	]:
		assert_str(_simulation.submit(ISLANDER_ID, order)).is_equal(UpgradeSystem.PLAIN)
	# Le village et son entrepôt gardent leurs niveaux.
	assert_str(_simulation.submit(
		ISLANDER_ID, UpgradeSystem.port_order(village.id)
	)).is_empty()


func test_a_village_keeps_no_room_to_grow() -> void:
	var map: SeaMap = _simulation._state.map
	var place: Vector2 = _reserved_place(map)
	var taken: PackedVector2Array = []
	for building: int in [Building.TOWER, Building.WAREHOUSE]:
		assert_str(BuildingGround.rejection_for(
			_balance, map, {}, PORTS[0], taken, building, place, 0, true
		)).is_empty()
	assert_str(BuildingGround.rejection_for(
		_balance, map, {}, PORTS[0], taken, Building.TOWER, place
	)).contains("agrandir le port")


func test_its_storehouse_stands_where_the_player_wants_and_roads_leave_from_it() -> void:
	var village: Port = _port(ISLANDER_ID)
	var map: SeaMap = _simulation._state.map
	_fill(village)
	village.opened = [Goods.FOOD]
	var place: Vector2 = _reserved_place(map)
	assert_str(_simulation.submit(ISLANDER_ID, BuildingSystem.build_order(
		village.id, Building.WAREHOUSE, place
	))).is_empty()
	_simulation.advance(0.1)
	assert_vector(village.roads[0][0]).is_equal_approx(
		Doorway.of_port(map, village.position, _balance)[0].place, Vector2.ONE * 0.1
	)
	TestMaps.finish_works(_simulation)
	assert_vector(village.building_places[0]).is_equal(place)
	assert_object(PortExtension.wing_at(map, Building.WAREHOUSE, place)).is_null()
	_simulation.advance(0.1)
	assert_float(village.roads[0][0].distance_to(place)).is_less(_balance.building_radius + 0.5)
	assert_bool(village.road_to(village.position).is_empty()).is_false()


func test_a_taken_village_refuses_the_wall_its_town_prevents() -> void:
	var village: Port = _port(ISLANDER_ID)
	_state_transfer(village)
	village.add_building(
		Building.SAWMILL, _simulation._state.map.port_plan(village.position).citadel()
	)
	_fill(village)
	assert_str(_simulation.submit(FRENCH_ID, BuildingSystem.build_order(
		village.id, Building.FORT, Vector2.ZERO
	))).contains("village")
	assert_str(_simulation.submit(FRENCH_ID, UpgradeSystem.building_order(
		village.id, village.building_places[0]
	))).is_empty()
	_simulation.advance(5.0)


func test_every_refused_extension_says_why() -> void:
	for faction: int in Lobby.FACTIONS:
		for extension: int in FarmExtension.NAMES:
			if not FarmExtension.is_known_by(faction, extension):
				assert_str(FarmExtensionSystem.foreign_text(faction, extension)).is_not_empty()


func _state_transfer(village: Port) -> void:
	_simulation._state.transfer_port(village, FRENCH_ID)


## Une place libre qu'un autre port garderait pour s'agrandir.
func _reserved_place(map: SeaMap) -> Vector2:
	for place: Vector2 in BuildingGround.places_around(PORTS[0], 30.0):
		if (
			place.distance_to(PORTS[0]) > _balance.port_radius
			and map.port_plan(PORTS[0]).is_reserved(place, _balance.building_radius)
			and BuildingGround.rejection_for(
				_balance, map, {}, PORTS[0], [], Building.WAREHOUSE, place, 0, true
			).is_empty()
		):
			return place
	return Vector2.INF
