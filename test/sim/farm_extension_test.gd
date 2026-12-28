extends GdUnitTestSuite
## Les extensions d'une exploitation : la réserve et le moulin, de 0 à cinq niveaux chacun,
## sans dépendre du niveau de la maison.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const FIELD: Vector2 = Vector2(0, 45)
const QUARRY: Vector2 = Vector2(45, 0)
const SAWMILL_PLACE: Vector2 = Vector2(-30, 0)
const HUT_PLACE: Vector2 = Vector2(-30, 30)
const PLENTY: int = 999
const RESERVE: StringName = FarmExtensionSystem.EXTEND_RESERVE
const MILL: StringName = FarmExtensionSystem.EXTEND_MILL
const BAKERY: StringName = FarmExtensionSystem.EXTEND_BAKERY
const WATER_SAW: StringName = FarmExtensionSystem.EXTEND_SAW
const NURSERY: StringName = FarmExtensionSystem.EXTEND_NURSERY

var _balance: Balance
var _simulation: Simulation
var _state: Match


func before_test() -> void:
	_balance = TestBalance.endless_day()
	var map := SeaMap.open_sea()
	map.deposits.append(Deposit.create(Goods.FOOD, FIELD))
	map.deposits.append(Deposit.create(Goods.STONE, QUARRY))
	TestMaps.plant(map, SAWMILL_PLACE + Vector2(0, -15), 30)
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(0, 300), Vector2(1000, 300)],
		_balance.target_score, map, [Vector2.ZERO, Vector2(1000, 0)]
	), _balance)
	_state = _simulation._state
	_port().opened = [Goods.FOOD]
	_port().add_building(Building.SAWMILL, SAWMILL_PLACE)
	_port().add_building(Building.FISHING_HUT, HUT_PLACE)
	for goods: int in [Goods.WOOD, Goods.FOOD, Goods.STONE, Goods.RUM, Goods.CLOTH]:
		_port().stockpile[goods] = PLENTY
	_simulation.advance(Simulation.STEP)


func test_a_level_one_field_gets_all_three_up_to_level_five_by_paying() -> void:
	for type: StringName in [RESERVE, MILL, BAKERY]:
		for level: int in Balance.MAX_LEVEL:
			assert_int(_level(type)).is_equal(level)
			var wood: int = _port().stock_of(Goods.WOOD)
			assert_str(_extend(type, Goods.FOOD)).is_empty()
			assert_int(wood - _port().stock_of(Goods.WOOD)).is_equal(
				_balance.extension_cost(level)[Goods.WOOD]
			)
			TestMaps.finish_works(_simulation)
		assert_int(_level(type)).is_equal(5)
		assert_str(_extend(type, Goods.FOOD)).contains("maximum")
	assert_int(_port().opened_level(Goods.FOOD)).is_equal(1)


func test_after_the_first_level_the_price_is_that_of_the_house() -> void:
	assert_dict(_balance.extension_cost(0)).is_equal({Goods.WOOD: 2})
	for level: int in range(1, Balance.MAX_LEVEL):
		assert_dict(_balance.extension_cost(level)).is_equal(
			_balance.upgrade_cost(Building.HOUSE, level)
		)
		assert_float(_balance.extension_time(level)).is_equal(_balance.upgrade_time[level - 1])


func test_each_level_of_the_mill_speeds_up_the_field_by_a_tenth() -> void:
	assert_array(_balance.mill_speed).is_equal([0.1, 0.2, 0.3, 0.4, 0.5])
	var cart: FarmCart = _state.farm_cart_for(_port(), Goods.FOOD)
	for level: int in Balance.MAX_LEVEL + 1:
		_port().mill_level = level
		_port().stockpile[Goods.FOOD] = 0
		cart.is_loading = false
		cart.step = FarmCart.Step.LOAD
		cart.carried = Goods.NONE
		_simulation.advance(Simulation.STEP)
		var walk: float = 2.0 * RoadSystem.length_of(cart.road) / _balance.cart_speed
		assert_float(cart.loading_time + walk).is_equal_approx(
			_balance.harvest_time / (1.0 + level * 0.1), 0.01
		)


func test_the_mill_does_nothing_for_the_fishing_hut() -> void:
	_port().mill_level = 5
	var cart: FarmCart = _state.farm_cart_at(HUT_PLACE)
	cart.is_loading = false
	_simulation.advance(Simulation.STEP)
	assert_float(cart.loading_time).is_equal_approx(_balance.loading_time_of(
		_port(), Goods.FOOD, RoadSystem.length_of(cart.road)
	), 0.01)


## Le bonus de chaque niveau, sur tout ce que bâtit cette colonie et elle seule.
func test_each_level_of_the_bakery_speeds_up_the_works_of_its_colony() -> void:
	assert_array(_balance.bakery_speed).is_equal([0.05, 0.1, 0.15, 0.2, 0.25])
	var other: Port = _state.add_port(FRENCH_ID, Vector2(500, 0))
	for goods: int in [Goods.WOOD, Goods.FOOD, Goods.STONE]:
		other.stockpile[goods] = PLENTY
	for level: int in Balance.MAX_LEVEL + 1:
		_port().bakery_level = level
		var speed: float = 1.0 + 0.05 * level
		var orders: Dictionary[Order, float] = {
			UpgradeSystem.exploitation_order(_port().id, Goods.FOOD): _balance.upgrade_time[0] / speed,
			FarmExtensionSystem.building_order(RESERVE, _port().id, SAWMILL_PLACE):
				_balance.extension_time(0) / speed,
			UpgradeSystem.port_order(_port().id): _balance.upgrade_time[0] / speed,
			UpgradeSystem.port_order(other.id): _balance.upgrade_time[0],
		}
		for order: Order in orders:
			assert_str(_simulation.submit(FRENCH_ID, order)).is_empty()
			var site: Worksite = _state.worksites.values()[-1]
			assert_float(site.work_time).is_equal_approx(orders[order], 0.01)
			_state.worksites.clear()


## Une colonie prise garde sa boulangerie, qui sert à son nouveau maître.
func test_a_captured_bakery_works_for_its_new_owner() -> void:
	_port().bakery_level = 5
	_state.transfer_port(_port(), PIRATE_ID)
	assert_str(_simulation.submit(
		PIRATE_ID, UpgradeSystem.exploitation_order(_port().id, Goods.FOOD)
	)).is_empty()
	assert_float(_state.worksites.values()[-1].work_time).is_equal_approx(
		_balance.upgrade_time[0] / 1.25, 0.01
	)


func test_a_bakery_needs_a_mill() -> void:
	assert_str(_extend(BAKERY, Goods.FOOD)).contains("moulin")
	_port().mill_level = 1
	assert_str(_extend(BAKERY, Goods.FOOD)).is_empty()


## Prise avec sa colonie, elle sert toujours, mais un autre camp ne sait pas l'améliorer.
func test_only_the_french_build_a_bakery() -> void:
	for faction: int in [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]:
		assert_bool(FarmExtension.is_known_by(faction, FarmExtension.BAKERY)).is_equal(
			faction == Faction.FRENCH
		)
	_port().mill_level = 1
	_port().bakery_level = 2
	_state.transfer_port(_port(), PIRATE_ID)
	assert_str(_simulation.submit(
		PIRATE_ID, FarmExtensionSystem.farm_order(BAKERY, _port().id, Goods.FOOD)
	)).contains("Seuls les Français")
	assert_int(_port().bakery_level).is_equal(2)


## Le moulin est français, comme la boulangerie : pris avec sa colonie, il sert encore.
func test_only_the_french_build_a_mill_but_a_captured_one_still_speeds_the_field() -> void:
	for faction: int in [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]:
		assert_bool(FarmExtension.is_known_by(faction, FarmExtension.MILL)).is_equal(
			faction == Faction.FRENCH
		)
	assert_bool(FarmExtension.is_known_by(Faction.SPANISH, FarmExtension.RESERVE)).is_true()
	_port().mill_level = 3
	var before: float = _port().harvest_speed(_balance, Goods.FOOD, 1, 3)
	_state.transfer_port(_port(), PIRATE_ID)
	assert_str(_simulation.submit(
		PIRATE_ID, FarmExtensionSystem.farm_order(MILL, _port().id, Goods.FOOD)
	)).contains("Seuls les Français")
	assert_int(_port().mill_level).is_equal(3)
	assert_float(_port().harvest_speed(_balance, Goods.FOOD, 1, 3)).is_equal_approx(before, 0.0001)
	assert_float(before).is_greater(_port().harvest_speed(_balance, Goods.FOOD, 1, 0))


func test_only_a_field_gets_a_mill() -> void:
	_port().opened.append(Goods.STONE)
	assert_str(_extend(MILL, Goods.STONE)).contains("champ")
	assert_str(_extend(BAKERY, Goods.STONE)).contains("ferme")
	for place: Vector2 in [SAWMILL_PLACE, HUT_PLACE]:
		assert_str(_extend_building(MILL, place)).contains("champ")
		assert_str(_extend_building(BAKERY, place)).contains("ferme")


func test_a_sawmill_and_a_hut_each_get_their_own_reserve() -> void:
	assert_str(_extend_building(RESERVE, SAWMILL_PLACE)).is_empty()
	TestMaps.finish_works(_simulation)
	assert_array(Array(_port().building_reserves)).is_equal([1, 0])
	assert_str(_extend_building(RESERVE, HUT_PLACE)).is_empty()
	TestMaps.finish_works(_simulation)
	assert_array(Array(_port().building_reserves)).is_equal([1, 1])
	assert_int(_level(RESERVE)).is_equal(0)
	# Une scierie détruite perd la sienne, et l'autre garde sa place.
	_port().building_reserves[1] = 3
	_port().remove_building(0)
	assert_array(Array(_port().building_reserves)).is_equal([3])


## Les Français n'ont ni scie à eau ni pépinière. Prises avec leur colonie, elles servent encore.
func test_only_the_spanish_and_the_pirates_build_a_water_saw_and_a_nursery() -> void:
	for faction: int in [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]:
		for extension: int in [FarmExtension.WATER_SAW, FarmExtension.NURSERY]:
			assert_bool(FarmExtension.is_known_by(faction, extension)).is_equal(
				faction != Faction.FRENCH
			)
	for type: StringName in [WATER_SAW, NURSERY]:
		assert_str(_extend_building(type, SAWMILL_PLACE)).contains("Les Français n'ont pas")
	assert_array(Array(_port().building_saws)).is_equal([0, 0])
	assert_array(Array(_port().building_nurseries)).is_equal([0, 0])
	_port().building_saws[0] = 3
	_state.transfer_port(_port(), PIRATE_ID)
	assert_str(_simulation.submit(
		PIRATE_ID, FarmExtensionSystem.building_order(WATER_SAW, _port().id, SAWMILL_PLACE)
	)).is_empty()
	assert_int(_port().building_saws[0]).is_equal(3)


func test_a_sawmill_gets_a_water_saw_and_a_nursery_up_to_level_five() -> void:
	_play_as(Faction.SPANISH)
	for type: StringName in [WATER_SAW, NURSERY]:
		for level: int in Balance.MAX_LEVEL:
			assert_int(_sawmill_level(type)).is_equal(level)
			assert_str(_extend_building(type, SAWMILL_PLACE)).is_empty()
			TestMaps.finish_works(_simulation)
		assert_int(_sawmill_level(type)).is_equal(5)
		assert_str(_extend_building(type, SAWMILL_PLACE)).contains("maximum")
		assert_str(_extend(type, Goods.FOOD)).contains("Seule une scierie")
		assert_str(_extend_building(type, HUT_PLACE)).contains("Seule une scierie")
	assert_int(_port().building_levels[0]).is_equal(1)
	var seen: Port = Port.from_dict(_port().to_dict(false))
	assert_int(FarmExtension.level_of(seen, FarmExtension.WATER_SAW, Goods.WOOD, 0)).is_equal(5)
	assert_int(FarmExtension.level_of(seen, FarmExtension.NURSERY, Goods.WOOD, 0)).is_equal(5)


func test_each_level_of_the_water_saw_gives_a_tenth_more_wood() -> void:
	_play_as(Faction.SPANISH)
	var cart: FarmCart = _state.farm_cart_at(SAWMILL_PLACE)
	for level: int in Balance.MAX_LEVEL + 1:
		_port().building_saws[0] = level
		_port().stockpile[Goods.WOOD] = 0
		cart.is_loading = false
		cart.step = FarmCart.Step.LOAD
		cart.carried = Goods.NONE
		_simulation.advance(Simulation.STEP)
		var walk: float = 2.0 * RoadSystem.length_of(cart.road) / _balance.cart_speed
		assert_float(cart.loading_time).is_equal_approx(
			_balance.sawmill_time / (1.0 + 0.1 * level) - walk, 0.01
		)


func test_an_exploitation_has_one_site_at_a_time() -> void:
	assert_str(_extend(RESERVE, Goods.FOOD)).is_empty()
	assert_str(_extend(MILL, Goods.FOOD)).contains("en cours")
	assert_str(_simulation.submit(
		FRENCH_ID, UpgradeSystem.exploitation_order(_port().id, Goods.FOOD)
	)).contains("en cours")


func test_refusals() -> void:
	assert_str(_extend(RESERVE, Goods.STONE)).contains("n'a pas cette exploitation")
	assert_str(_extend_building(RESERVE, Vector2(5, 5))).contains("pas d'exploitation")
	assert_str(_simulation.submit(
		PIRATE_ID, FarmExtensionSystem.farm_order(RESERVE, _port().id, Goods.FOOD)
	)).contains("pas à vous")
	_port().stockpile = {}
	assert_str(_extend(RESERVE, Goods.FOOD)).is_not_empty()


func test_everyone_sees_the_levels() -> void:
	_port().mill_level = 2
	_port().bakery_level = 4
	_port().reserve_levels[Goods.FOOD] = 3
	_port().building_reserves[0] = 4
	var seen: Port = Port.from_dict(_port().to_dict(false))
	assert_int(seen.mill_level).is_equal(2)
	assert_int(seen.bakery_level).is_equal(4)
	assert_int(FarmExtension.level_of(seen, FarmExtension.RESERVE, Goods.FOOD, -1)).is_equal(3)
	assert_int(FarmExtension.level_of(seen, FarmExtension.RESERVE, Goods.WOOD, 0)).is_equal(4)
	assert_int(FarmExtension.level_of(seen, FarmExtension.MILL, Goods.FOOD, 1)).is_equal(0)


## Le joueur choisit la place dans le cercle de l'exploitation, et tourne l'extension.
func test_the_player_chooses_the_place_of_an_extension() -> void:
	var place: Vector2 = _room_for(
		_state, _port(), _domain(Goods.FOOD), FarmExtension.MILL
	)
	assert_vector(place).is_not_equal(_domain(Goods.FOOD).usual_place(FarmExtension.MILL))
	assert_str(_simulation.submit(FRENCH_ID, FarmExtensionSystem.at(_order(MILL), place, 3))).is_empty()
	# Sa place est prise dès le début des travaux.
	assert_str(_simulation.submit(FRENCH_ID, Order.create(
		BuildingSystem.ORDERS[Building.WAREHOUSE], [], place, _port().id
	))).is_not_empty()
	TestMaps.finish_works(_simulation)
	assert_int(_level(MILL)).is_equal(1)
	var spot: ExtensionSpot = _domain(Goods.FOOD).spot_of(FarmExtension.MILL)
	assert_vector(spot.place).is_equal_approx(place, Vector2.ONE * 0.01)
	assert_int(spot.turn).is_equal(3)
	# L'adversaire et le joueur la voient au même endroit.
	var seen: Port = Port.from_dict(_port().to_dict(false))
	assert_vector(seen.extension_spots[0].place).is_equal_approx(place, Vector2.ONE * 0.01)
	# L'améliorer la laisse où elle est, même si l'ordre dit autre chose.
	assert_str(_simulation.submit(
		FRENCH_ID, FarmExtensionSystem.at(_order(MILL), place + Vector2(5, 0))
	)).is_empty()
	TestMaps.finish_works(_simulation)
	assert_int(_port().extension_spots.size()).is_equal(1)
	assert_vector(_port().extension_spots[0].place).is_equal_approx(place, Vector2.ONE * 0.01)


func test_a_bad_place_is_refused() -> void:
	assert_str(_refusal_at(MILL, FIELD + Vector2(0, 40))).contains("trop loin")
	assert_str(_refusal_at(MILL, FIELD + Vector2(-24, 0))).contains("trop loin")
	assert_str(_refusal_at(MILL, FIELD)).contains("occupe cette place")
	assert_str(_refusal_at(MILL, _state.map.farmhouse_place(_state.map.deposits[0]))).contains("maison")
	var order: Order = _order(MILL)
	for text: String in ["ici", "nan 3 0", "1 2", "inf 0 0"]:
		order.text = text
		assert_str(_simulation.submit(FRENCH_ID, order)).is_not_empty()
	# Deux extensions ne se chevauchent pas.
	assert_str(_extend(MILL, Goods.FOOD)).is_empty()
	TestMaps.finish_works(_simulation)
	var mill: Vector2 = _domain(Goods.FOOD).spot_of(FarmExtension.MILL).place
	assert_str(_refusal_at(RESERVE, mill + Vector2(2, 0))).is_not_empty()


## Une clôture n'entoure que son domaine : ni un bâtiment, ni un autre gisement.
func test_the_fence_encloses_nothing_else() -> void:
	assert_str(_extend(MILL, Goods.FOOD)).is_empty()
	TestMaps.finish_works(_simulation)
	for place: Vector2 in _domain(Goods.FOOD).outline():
		var inside: Vector2 = place.lerp(FIELD, 0.2)
		assert_str(BuildingGround.refusal_of_farms(
			_balance, _state.map, _port(), [], inside
		)).contains("clôture")
	assert_str(BuildingGround.refusal_of_farms(
		_balance, _state.map, _port(), [], Vector2(0, -40)
	)).is_empty()


## Sur la vraie carte, chaque exploitation a de la place pour toutes ses extensions.
func test_every_farm_of_the_real_map_has_room_for_its_extensions() -> void:
	var map: SeaMap = CaribbeanMap.create()
	for deposit: Deposit in map.deposits:
		var home: Vector2 = map.nearest_port(deposit.position)
		var state := Match.new(_balance, 1000, map)
		state.add_player(FRENCH_ID, Faction.FRENCH)
		var port: Port = state.add_port(FRENCH_ID, home)
		for extension: int in FarmExtension.NAMES:
			if not FarmExtension.is_allowed(extension, deposit.goods, -1):
				continue
			var domain: FarmDomain = FarmDomain.of_farm(_balance, map, port, [], deposit)
			var place: Vector2 = _room_for(state, port, domain, extension)
			assert_bool(place.is_finite()).override_failure_message(
				"%s en %s : pas de place pour %s" % [
					Deposit.EXPLOITATIONS[deposit.goods], deposit.position, FarmExtension.NAMES[extension]
				]
			).is_true()
			port.extension_spots.append(ExtensionSpot.create(extension, deposit.position, place))


func _room_for(state: Match, port: Port, domain: FarmDomain, extension: int) -> Vector2:
	for reach: float in [13.0, 11.0, 15.0, 9.0, 17.0, 7.0, 19.0, 21.0]:
		for side: int in 32:
			var place: Vector2 = domain.home + Vector2.from_angle(TAU * side / 32.0) * reach
			if ExtensionGround.rejection_for(
				_balance, state.map, port, [], domain,
				ExtensionSpot.create(extension, domain.home, place)
			).is_empty():
				return place
	return Vector2.INF


func _domain(goods: int) -> FarmDomain:
	return FarmDomain.of_farm(
		_balance, _state.map, _port(), _state.worksites_of(_port()),
		_state.map.deposit_for(Vector2.ZERO, _balance.harvest_range, goods)
	)


func _play_as(faction: int) -> void:
	_state.players[FRENCH_ID].faction = faction


func _order(type: StringName) -> Order:
	return FarmExtensionSystem.farm_order(type, _port().id, Goods.FOOD)


func _refusal_at(type: StringName, place: Vector2) -> String:
	return FarmExtensionSystem.new().rejection_for(
		_state, FRENCH_ID, FarmExtensionSystem.at(_order(type), place)
	)


func _extend(type: StringName, goods: int) -> String:
	return _simulation.submit(
		FRENCH_ID, FarmExtensionSystem.farm_order(type, _port().id, goods)
	)


func _extend_building(type: StringName, place: Vector2) -> String:
	return _simulation.submit(
		FRENCH_ID, FarmExtensionSystem.building_order(type, _port().id, place)
	)


func _level(type: StringName) -> int:
	return FarmExtension.level_of(
		_port(), FarmExtensionSystem.EXTENSIONS[type], Goods.FOOD, -1
	)


func _sawmill_level(type: StringName) -> int:
	return FarmExtension.level_of(
		_port(), FarmExtensionSystem.EXTENSIONS[type], Goods.WOOD, 0
	)


func _port() -> Port:
	return _state.ports.values()[0]
