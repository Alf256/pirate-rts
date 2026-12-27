extends GdUnitTestSuite
## Arsenal royal : on y change un module, et tout module y coûte moins cher. Le joueur 1 est
## français, le 2 pirate ; leurs navires portent les mêmes numéros.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const STOCK: int = 20

var _balance: Balance
var _simulation: Simulation
var _ship: Ship
var _port: Port


func before_test() -> void:
	_balance = TestBalance.same_ships()
	_balance.storm_count = 0
	_simulation = TestFleet.without_flagships(Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(20, 0), Vector2(20, 900)],
		1000, SeaMap.open_sea(), [Vector2.ZERO, Vector2(0, 900)]
	), _balance))
	for port: Port in _simulation._state.ports.values():
		for goods: int in Goods.ALL:
			port.stockpile[goods] = STOCK
	_ship = _simulation._state.ships[1]
	_ship.level = 3
	_ship.modules = [ShipModule.LARGE_HOLD, ShipModule.LONG_GUNS]
	_port = _simulation._state.ports_of(FRENCH_ID)[0]


func test_only_an_arsenal_changes_a_module() -> void:
	assert_str(_install(ShipModule.LIGHT_CARRIAGES)).contains("arsenal royal")
	_give_arsenal(_port, 1)
	assert_str(_install(ShipModule.LIGHT_CARRIAGES)).is_empty()
	assert_array(_ship.modules).is_equal([ShipModule.LARGE_HOLD, ShipModule.LIGHT_CARRIAGES])
	assert_str(_install(ShipModule.LIGHT_CARRIAGES)).is_not_empty()
	assert_str(_install(ShipModule.GRAPNELS)).is_not_empty()
	# L'emplacement libre se remplit comme avant.
	assert_str(_install(ShipModule.LARGE_RUDDER)).is_empty()
	assert_array(_ship.modules).is_equal(
		[ShipModule.LARGE_HOLD, ShipModule.LIGHT_CARRIAGES, ShipModule.LARGE_RUDDER]
	)


func test_an_arsenal_out_of_reach_does_not_count() -> void:
	var near: Port = _simulation._state.add_port(FRENCH_ID, Vector2(300, 0))
	_give_arsenal(_port, 3)
	_ship.position = Vector2(300, 0)
	assert_str(_install(ShipModule.LIGHT_CARRIAGES)).contains("arsenal royal")
	# Le port où mouille le navire paie seul, au prix plein.
	assert_str(_install(ShipModule.DOUBLED_HULL)).contains("Il manque")
	near.stockpile = _balance.module_cost[ShipModule.DOUBLED_HULL].duplicate()
	assert_str(_install(ShipModule.DOUBLED_HULL)).is_empty()
	assert_int(near.stock_of(Goods.WOOD)).is_equal(0)
	assert_int(_spent()).is_equal(0)


func test_each_level_lowers_the_price_but_never_to_nothing() -> void:
	for level: int in [1, 2, 3]:
		_give_arsenal(_port, level)
		for module: int in ShipModule.ALL:
			var price: Dictionary[int, int] = _balance.module_cost[module]
			assert_int(Cost.units(UniqueBuilding.module_price(_balance, price, level))).is_equal(
				maxi(Cost.units(price) - _balance.royal_arsenal_discount[level - 1], 1)
			)
	assert_str(_install(ShipModule.DOUBLED_HULL)).is_empty()
	# 4 bois et 2 pierres, trois de moins sur la ressource la plus demandée.
	assert_int(_port.stock_of(Goods.WOOD)).is_equal(STOCK - 1)
	assert_int(_port.stock_of(Goods.STONE)).is_equal(STOCK - 2)


func test_a_full_hold_keeps_its_large_hold() -> void:
	_give_arsenal(_port, 1)
	_ship.hold.resize(_balance.holds_of(_ship))
	_ship.hold.fill(Goods.FURS)
	assert_str(_install(ShipModule.REINFORCED_SAILS)).contains("Décharge")
	_ship.hold.pop_back()
	assert_str(_install(ShipModule.REINFORCED_SAILS)).is_empty()
	assert_int(_ship.hold.size()).is_equal(_balance.holds_of(_ship))


func test_a_weaker_hull_never_sinks_the_ship() -> void:
	_give_arsenal(_port, 1)
	_install(ShipModule.DOUBLED_HULL)
	_ship.hull = 5.0
	assert_str(_install(ShipModule.LARGE_RUDDER)).is_empty()
	assert_float(_ship.hull).is_equal(5.0)
	_ship.modules[2] = ShipModule.DOUBLED_HULL
	_ship.hull = _balance.max_hull_of(_ship)
	_install(ShipModule.LARGE_RUDDER)
	assert_float(_ship.hull).is_equal(_balance.max_hull_of(_ship))


func test_a_taken_arsenal_serves_its_new_owner() -> void:
	_give_arsenal(_port, 1)
	_simulation._state.transfer_port(_port, PIRATE_ID)
	var ship: Ship = _simulation._state.ships[2]
	ship.modules = [ShipModule.GRAPNELS]
	ship.position = Vector2(20, 0)
	assert_str(_simulation.submit(
		PIRATE_ID, ModuleSystem.install_order(2, ShipModule.REINFORCED_SAILS)
	)).is_empty()
	assert_array(ship.modules).is_equal([ShipModule.REINFORCED_SAILS])


func _install(module: int) -> String:
	return _simulation.submit(FRENCH_ID, ModuleSystem.install_order(1, module))


func _give_arsenal(port: Port, level: int) -> void:
	if not port.has_building(Building.ROYAL_ARSENAL):
		port.add_building(Building.ROYAL_ARSENAL, port.position + Vector2(-20, 0))
	port.building_levels[0] = level


## Ressources sorties du premier port français.
func _spent() -> int:
	var left: int = 0
	for goods: int in Goods.ALL:
		left += _port.stock_of(goods)
	return STOCK * Goods.ALL.size() - left
