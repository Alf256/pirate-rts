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
	_balance = Balance.new()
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
		_finish(level)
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
		FRENCH_ID, UpgradeSystem.building_order(_unit().id, SAWMILL_PLACE)
	)).is_empty()
	_finish(1)
	assert_int(_port().building_level(Building.SAWMILL)).is_equal(2)
	_port().stockpile[Goods.WOOD] = 0
	_simulation.advance(_balance.sawmill_time + 5.0)
	assert_float(_whole_time(Goods.WOOD)).is_equal_approx(_balance.sawmill_time / 1.15, 0.01)


func test_everyone_sees_the_level_but_not_the_work() -> void:
	_state.add_soldiers(PIRATE_ID, FIELD + Vector2(30, 0))
	assert_str(_upgrade(Goods.FOOD)).is_empty()
	_simulation.advance(30.0)
	assert_bool(_view(FRENCH_ID).settlers[_unit().id].is_upgrading).is_true()
	assert_int(_view(FRENCH_ID).settlers[_unit().id].opening_goods).is_equal(Goods.FOOD)
	for unit: Settlers in _view(PIRATE_ID).settlers.values():
		assert_bool(unit.is_upgrading).is_false()
		assert_int(unit.opening_goods).is_equal(Goods.NONE)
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
	var second: Settlers = _state.add_settlers(_port())
	assert_str(_upgrade(Goods.FOOD)).is_empty()
	assert_str(_simulation.submit(
		FRENCH_ID, UpgradeSystem.exploitation_order(second.id, Goods.FOOD)
	)).contains("travaillent déjà")
	assert_str(_simulation.submit(
		FRENCH_ID, UpgradeSystem.exploitation_order(second.id, Goods.GOLD)
	)).is_empty()


func test_the_house_cannot_be_built_alone_any_more() -> void:
	for faction: int in [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]:
		assert_array(Building.of_faction(faction)).not_contains([Building.HOUSE])
	assert_bool(BuildingSystem.ORDERS.has(Building.HOUSE)).is_false()


## Sur la vraie carte : à côté du gisement, sur un sol où bâtir, sans gêner personne.
func test_every_house_has_a_good_place_on_the_real_map() -> void:
	var map: SeaMap = CaribbeanMap.create()
	for deposit: Deposit in map.deposits:
		var place: Vector2 = map.farmhouse_place(deposit)
		assert_float(place.distance_to(deposit.position)).is_equal_approx(
			Farmhouse.DISTANCE, 0.01
		)
		assert_str(BuildingGround.refusal_of_ground(
			_balance, map, Building.HOUSE, place
		)).is_empty()
		assert_array(map.forest().near(place, _balance.building_radius)).is_empty()
		for port: Vector2 in map.all_ports():
			assert_float(port.distance_to(place)).is_greater(
				_balance.port_radius + _balance.building_radius
			)
			for reserved: Vector2 in map.extension_places(port):
				assert_float(reserved.distance_to(place)).is_greater_equal(
					_balance.building_radius * 2.0
				)


func test_nothing_is_built_on_the_place_of_a_house() -> void:
	var place: Vector2 = _state.map.farmhouse_place(_state.map.deposits[0])
	assert_str(_simulation.submit(
		FRENCH_ID, BuildingSystem.build_order(_unit().id, Building.DISTILLERY, place)
	)).contains("maison")


func _upgrade(goods: int) -> String:
	return _simulation.submit(FRENCH_ID, UpgradeSystem.exploitation_order(_unit().id, goods))


## Marche jusqu'à l'ouvrage comprise.
func _finish(level: int) -> void:
	_simulation.advance(_balance.upgrade_time[level - 1] + 120.0 / _balance.settlers_speed)


## Durée d'une cargaison, du chargement au retour de la charrette.
func _whole_time(goods: int) -> float:
	var cart: FarmCart = (
		_state.farm_cart_at(SAWMILL_PLACE) if goods == Goods.WOOD
		else _state.farm_cart_for(_port(), goods)
	)
	return cart.loading_time + 2.0 * RoadSystem.length_of(cart.road) / _balance.cart_speed


func _unit() -> Settlers:
	return _state.settlers_of(_port())[0]


func _port() -> Port:
	return _state.ports.values()[0]


func _seen(player_id: int) -> Port:
	return _view(player_id).ports[_port().id]


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())
