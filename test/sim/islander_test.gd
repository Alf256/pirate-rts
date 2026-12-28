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
	for goods: int in [Goods.WOOD, Goods.FOOD, Goods.STONE, Goods.FURS]:
		assert_bool(Goods.can_harvest(Faction.ISLANDER, goods)).is_true()
	for goods: int in [Goods.GOLD, Goods.SPICES, Goods.RUM, Goods.CLOTH, Goods.GUNPOWDER, Goods.INDIGO]:
		assert_bool(Goods.can_obtain(Faction.ISLANDER, goods)).is_false()


func test_a_village_can_pay_every_level() -> void:
	for level: int in range(1, Balance.MAX_LEVEL):
		var price: Dictionary[int, int] = Cost.for_faction(
			_balance.upgrade_cost(Building.NONE, level), Faction.ISLANDER
		)
		assert_dict(price).is_not_empty()
		for goods: int in price:
			assert_bool(Goods.can_obtain(Faction.ISLANDER, goods)).is_true()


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


func test_a_village_recruits_nobody_and_says_so() -> void:
	var village: Port = _port(ISLANDER_ID)
	_fill(village)
	assert_bool(Barracks.is_in(_balance, village)).is_false()
	assert_str(Barracks.advice(_balance, ISLANDER_ID)).is_not_empty()
	assert_str(
		_simulation.submit(ISLANDER_ID, SoldiersSystem.recruit_order(village.id))
	).is_equal(Barracks.advice(_balance, ISLANDER_ID))
	assert_dict(_simulation.view_for(ISLANDER_ID).soldiers).is_empty()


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


func test_gatherers_have_no_mill_but_a_reserve() -> void:
	assert_bool(FarmExtension.is_known_by(Faction.ISLANDER, FarmExtension.MILL)).is_false()
	assert_bool(FarmExtension.is_known_by(Faction.PIRATE, FarmExtension.MILL)).is_true()
	assert_bool(FarmExtension.is_known_by(Faction.ISLANDER, FarmExtension.RESERVE)).is_true()
	var village: Port = _port(ISLANDER_ID)
	village.opened = [Goods.FOOD]
	_fill(village)
	assert_str(_simulation.submit(ISLANDER_ID, FarmExtensionSystem.farm_order(
		FarmExtensionSystem.EXTEND_MILL, village.id, Goods.FOOD
	))).contains("moulin")


func test_every_refused_extension_says_why() -> void:
	for faction: int in Lobby.FACTIONS:
		for extension: int in FarmExtension.NAMES:
			if not FarmExtension.is_known_by(faction, extension):
				assert_bool(FarmExtensionSystem.FOREIGN.has(extension)).is_true()
