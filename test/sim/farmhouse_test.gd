extends GdUnitTestSuite
## La maison d'une exploitation : cinq niveaux, qui accélèrent cette exploitation seule. Le
## port français est à l'origine.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const FIELD: Vector2 = Vector2(40, 0)
const MINE: Vector2 = Vector2(0, 45)
const PIRATE_PORT: Vector2 = Vector2(1000, 0)
const SAWMILL_PLACE: Vector2 = Vector2(-30, 0)
const GROVE: Vector2 = Vector2(-42, 0)
const PLENTY: int = 999

var _balance: Balance
var _simulation: Simulation
var _state: Match


func before_test() -> void:
	_balance = TestBalance.endless_day()
	_balance.port_cannon_damage = 0.0
	var map := SeaMap.open_sea()
	map.deposits.append(Deposit.create(Goods.FOOD, FIELD))
	map.deposits.append(Deposit.create(Goods.GOLD, MINE))
	TestMaps.plant(map, GROVE, 40)
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(0, 300), PIRATE_PORT + Vector2(0, 300)],
		_balance.target_score, map, [Vector2.ZERO, PIRATE_PORT]
	), _balance)
	_state = _simulation._state
	_port().opened = [Goods.FOOD, Goods.GOLD]
	_port().add_building(Building.SAWMILL, SAWMILL_PLACE)
	for goods: int in [Goods.WOOD, Goods.FOOD, Goods.STONE, Goods.RUM, Goods.CLOTH]:
		_port().stockpile[goods] = PLENTY
	_simulation.advance(Simulation.STEP)


func test_an_exploitation_goes_from_level_one_to_five_by_paying() -> void:
	for level: int in range(1, Balance.MAX_LEVEL):
		assert_int(_seen(FRENCH_ID).opened_level(Goods.FOOD)).is_equal(level)
		var wood: int = _port().stock_of(Goods.WOOD)
		assert_str(_upgrade(Goods.FOOD)).is_empty()
		assert_int(wood - _port().stock_of(Goods.WOOD)).is_equal(
			_balance.upgrade_cost(Building.HOUSE, level)[Goods.WOOD]
		)
		TestMaps.finish_works(_simulation)
	assert_int(_port().opened_level(Goods.FOOD)).is_equal(5)
	assert_int(_port().opened_level(Goods.GOLD)).is_equal(1)
	assert_str(_upgrade(Goods.FOOD)).contains("maximum")


func test_each_level_speeds_up_this_exploitation_alone() -> void:
	assert_array(_balance.exploitation_speed).is_equal([0.0, 0.15, 0.3, 0.45, 0.6])
	for level: int in range(1, Balance.MAX_LEVEL + 1):
		_port().opened_levels[Goods.FOOD] = level
		_port().stockpile[Goods.GOLD] = 0
		_port().stockpile[Goods.FOOD] = 0
		# Le chargement en cours garde sa durée : le suivant suit le niveau.
		_simulation.advance(_balance.harvest_time + 5.0)
		assert_float(_whole_time(Goods.FOOD)).is_equal_approx(
			_balance.harvest_time / (1.0 + _balance.exploitation_speed[level - 1]), 0.01
		)
		assert_float(_whole_time(Goods.GOLD)).is_equal_approx(_balance.harvest_time, 0.01)


func test_a_sawmill_improves_the_same_way() -> void:
	assert_float(_whole_time(Goods.WOOD)).is_equal_approx(_balance.sawmill_time, 0.01)
	_port().stockpile[Goods.WOOD] = 5
	_port().level = 5
	assert_dict(_balance.upgrade_cost(Building.SAWMILL, 1)).is_equal(
		_balance.upgrade_cost(Building.HOUSE, 1)
	)
	assert_str(_simulation.submit(
		FRENCH_ID, UpgradeSystem.building_order(_port().id, SAWMILL_PLACE)
	)).is_empty()
	TestMaps.finish_works(_simulation)
	assert_int(_port().building_level(Building.SAWMILL)).is_equal(2)
	_port().stockpile[Goods.WOOD] = 0
	_simulation.advance(_balance.sawmill_time + 5.0)
	assert_float(_whole_time(Goods.WOOD)).is_equal_approx(_balance.sawmill_time / 1.15, 0.01)


func test_everyone_sees_the_level_but_not_the_price() -> void:
	_state.add_soldiers(PIRATE_ID, FIELD + Vector2(30, 0))
	assert_str(_upgrade(Goods.FOOD)).is_empty()
	_simulation.advance(30.0)
	assert_int(_view(FRENCH_ID).worksites_of(_port().id)[0].goods).is_equal(Goods.FOOD)
	assert_dict(_view(FRENCH_ID).worksites_of(_port().id)[0].price).is_not_empty()
	for site: Worksite in _view(PIRATE_ID).worksites.values():
		assert_dict(site.price).is_empty()
	_port().opened_levels[Goods.FOOD] = 3
	assert_int(_seen(PIRATE_ID).opened_level(Goods.FOOD)).is_equal(3)


func test_a_captured_exploitation_keeps_its_level() -> void:
	_port().opened_levels[Goods.FOOD] = 4
	_state.transfer_port(_port(), PIRATE_ID)
	_simulation.advance(1.0)
	assert_int(_port().owner_id).is_equal(PIRATE_ID)
	assert_int(_port().opened_level(Goods.FOOD)).is_equal(4)


func test_a_destroyed_sawmill_loses_its_level() -> void:
	_port().building_levels[0] = 4
	BuildingRepairSystem.damage(_state, _port(), SAWMILL_PLACE, 9999.0)
	assert_int(_port().building_level(Building.SAWMILL)).is_equal(0)
	_port().add_building(Building.SAWMILL, SAWMILL_PLACE)
	assert_int(_port().building_level(Building.SAWMILL)).is_equal(1)


func test_impossible_upgrades_are_refused() -> void:
	assert_str(_upgrade(Goods.STONE)).contains("pas cette exploitation")
	assert_str(_upgrade(Goods.WOOD)).contains("pas cette exploitation")
	assert_str(_upgrade(Goods.FOOD)).is_empty()
	assert_str(_simulation.submit(
		FRENCH_ID, UpgradeSystem.exploitation_order(_port().id, Goods.FOOD)
	)).contains("déjà en cours")
	assert_str(_simulation.submit(
		FRENCH_ID, UpgradeSystem.exploitation_order(_port().id, Goods.GOLD)
	)).is_empty()


func test_the_house_cannot_be_built_alone_any_more() -> void:
	for faction: int in [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]:
		assert_array(Building.of_faction(faction)).not_contains([Building.HOUSE])
	assert_bool(BuildingSystem.ORDERS.has(Building.HOUSE)).is_false()


## Sur la vraie carte : contre le gisement, sur un sol où bâtir, sans gêner personne.
func test_every_house_has_a_good_yard_on_the_real_map() -> void:
	var map: SeaMap = CaribbeanMap.create()
	for deposit: Deposit in map.deposits:
		var yard: FarmYard = map.farm_yard(deposit)
		assert_str(BuildingGround.refusal_of_ground(
			_balance, map, Building.HOUSE, yard.place
		)).is_empty()
		for edge: Vector2 in yard.edges():
			assert_float(map.height_at(edge)).is_greater(Farmhouse.LOWEST)
		assert_array(Array(map.forest().near(yard.place, yard.reach())).filter(
			func(tree: int) -> bool: return is_zero_approx(
				yard.distance_to(map.forest().position_of(tree))
			)
		)).is_empty()
		for port: Vector2 in map.all_ports():
			assert_float(yard.distance_to(port)).is_greater_equal(_balance.port_radius)
			for wing: PortWing in map.port_plan(port).wings.values():
				for point: Vector2 in wing.spine():
					assert_float(yard.distance_to(point)).is_greater(PortPlan.WING_DEPTH)


## La maison et le champ sont une seule ferme : la cour touche la clôture, sans vide.
func test_the_yard_of_a_house_touches_its_field() -> void:
	var map: SeaMap = CaribbeanMap.create()
	for deposit: Deposit in map.deposits:
		if deposit.rock != Vector2.ZERO:
			continue
		var yard: FarmYard = map.farm_yard(deposit)
		var port: Vector2 = map.nearest_port(deposit.position)
		var outward: Vector2 = yard.outward.rotated(-map.gate_turn(deposit, port))
		# Un des trois côtés sans ouverture.
		assert_float(outward.dot(Vector2.DOWN)).is_less(0.01)
		var reach: float = absf(outward.dot(FarmGate.FENCE))
		var away: float = (yard.place - deposit.position).dot(yard.outward) - FarmYard.DEPTH / 2.0
		assert_float(away).is_equal_approx(reach, 0.01)
		assert_float(yard.width).is_equal_approx(
			2.0 * absf(outward.orthogonal().dot(FarmGate.FENCE)), 0.01
		)


## La cour d'un champ garde la place d'un moulin, celle d'une carrière la place d'une
## indigoterie, à côté de la maison mais pas contre elle.
func test_every_field_and_quarry_keeps_room_for_its_extension_on_the_real_map() -> void:
	var map: SeaMap = CaribbeanMap.create()
	for deposit: Deposit in map.deposits:
		var yard: FarmYard = map.farm_yard(deposit)
		assert_bool(yard.mill_side != 0).is_equal(deposit.goods in [Goods.FOOD, Goods.STONE])
		if yard.mill_side == 0:
			continue
		var place: Vector2 = yard.mill_place()
		assert_float(yard.distance_to(place)).is_equal(0.0)
		assert_float(place.distance_to(yard.place)).is_between(7.0, 9.5)
		var why: String = "Extension en %s" % place
		# Une pente s'aplanit, mais rien ne cache la maison ni le moulin au joueur.
		assert_float(map.height_at(place)).override_failure_message(why).is_greater(Farmhouse.LOWEST)
		for spot: Vector2 in [yard.place, place]:
			assert_bool(Farmhouse._is_hidden(map, spot)).override_failure_message(why).is_false()
		assert_array(Array(map.forest().near(place, FarmYard.MILL_ROOM))).is_empty()


## À l'opposé du moulin, chez tous les champs : n'importe quel camp peut y prendre une colonie.
func test_every_field_keeps_room_for_a_bakery_on_the_real_map() -> void:
	var map: SeaMap = CaribbeanMap.create()
	for deposit: Deposit in map.deposits:
		var yard: FarmYard = map.farm_yard(deposit)
		assert_bool(yard.has_wheat).is_equal(deposit.goods == Goods.FOOD)
		if not yard.has_wheat:
			continue
		var place: Vector2 = map.bakery_place(deposit)
		assert_float(yard.distance_to(place)).is_equal(0.0)
		assert_float(place.distance_to(yard.mill_place())).is_greater(FarmYard.WIDTH)
		assert_float(map.height_at(place)).is_greater(Farmhouse.LOWEST)
		assert_array(Array(map.forest().near(place, FarmYard.BAKERY_ROOM))).is_empty()


func test_nothing_is_built_on_the_place_of_a_bakery() -> void:
	var place: Vector2 = _state.map.bakery_place(_state.map.deposits[0])
	assert_str(_simulation.submit(
		FRENCH_ID, BuildingSystem.build_order(_port().id, Building.DISTILLERY, place)
	)).contains("maison")


func test_nothing_is_built_on_the_place_of_a_mill() -> void:
	var place: Vector2 = _state.map.mill_place(_state.map.deposits[0])
	assert_str(_simulation.submit(
		FRENCH_ID, BuildingSystem.build_order(_port().id, Building.DISTILLERY, place)
	)).contains("maison")


func test_nothing_is_built_on_the_place_of_a_house() -> void:
	var place: Vector2 = _state.map.farmhouse_place(_state.map.deposits[0])
	assert_str(_simulation.submit(
		FRENCH_ID, BuildingSystem.build_order(_port().id, Building.DISTILLERY, place)
	)).contains("maison")


func _upgrade(goods: int) -> String:
	return _simulation.submit(FRENCH_ID, UpgradeSystem.exploitation_order(_port().id, goods))


## Durée d'une cargaison, du chargement au retour de la charrette.
func _whole_time(goods: int) -> float:
	var cart: FarmCart = (
		_state.farm_cart_at(SAWMILL_PLACE) if goods == Goods.WOOD
		else _state.farm_cart_for(_port(), goods)
	)
	return cart.loading_time + 2.0 * RoadSystem.length_of(cart.road) / _balance.cart_speed


func _port() -> Port:
	return _state.ports.values()[0]


func _seen(player_id: int) -> Port:
	return _view(player_id).ports[_port().id]


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())
