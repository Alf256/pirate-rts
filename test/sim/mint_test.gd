extends GdUnitTestSuite
## Hôtel des monnaies : 1 or remplace plusieurs ressources manquantes dans un prix. Le
## joueur 1 est espagnol, le 2 français ; chacun a un port et un navire à côté.

const SPANISH_ID: int = 1
const FRENCH_ID: int = 2

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _port: Port


func before_test() -> void:
	_balance = TestBalance.same_ships()
	_balance.storm_count = 0
	_balance.sawmill_cost = {}  # Le bois gardé est testé dans sawmill_test.
	_balance.port_repair_per_second = 0.0
	_simulation = TestFleet.without_flagships(Simulation.new(MatchConfig.create(
		[Faction.SPANISH, Faction.FRENCH], [Vector2(20, 0), Vector2(20, 900)],
		1000, SeaMap.open_sea(), [Vector2.ZERO, Vector2(0, 900)]
	), _balance))
	_state = _simulation._state
	_port = _state.ports_of(SPANISH_ID)[0]
	_port.stockpile.clear()
	for player: Player in _state.players.values():
		player.max_ships = 3


func test_gold_replaces_what_is_missing_at_each_level() -> void:
	# 3 bois et 1 pierre, dont 1 bois en stock : il manque 3 ressources.
	_balance.shipyard_cost = {Goods.WOOD: 3, Goods.STONE: 1}
	for level: int in [0, 1, 2, 3]:
		_set_mint(_port, level)
		_port.stockpile = {Goods.WOOD: 1, Goods.GOLD: 5}
		if level == 0:
			assert_str(_build()).contains("2 bois").contains("1 pierre")
			continue
		assert_str(_build()).is_empty()
		assert_int(_port.stock_of(Goods.WOOD)).is_equal(0)
		assert_int(_port.stock_of(Goods.GOLD)).is_equal(
			5 - ceili(3.0 / _balance.mint_gold_worth[level - 1])
		)
		_simulation.advance(_balance.building_time + 30.0)


func test_goods_in_stock_are_spent_first_and_gold_is_kept() -> void:
	_set_mint(_port, 3)
	_port.stockpile = {Goods.WOOD: 9, Goods.STONE: 9, Goods.GOLD: 5}
	assert_str(_build()).is_empty()
	assert_int(_port.stock_of(Goods.GOLD)).is_equal(5)


func test_too_little_gold_buys_nothing() -> void:
	_balance.shipyard_cost = {Goods.WOOD: 3, Goods.GOLD: 1}
	_set_mint(_port, 1)
	_port.stockpile = {Goods.GOLD: 2}
	assert_str(_build()).contains("3 bois")
	assert_int(_port.stock_of(Goods.GOLD)).is_equal(2)
	_port.stockpile[Goods.GOLD] = 3
	assert_str(_build()).is_empty()
	assert_int(_port.stock_of(Goods.GOLD)).is_equal(0)


func test_a_cancelled_ship_gives_back_the_gold_really_paid() -> void:
	_set_mint(_port, 1)
	_port.stockpile = {Goods.GOLD: 5}
	assert_str(_simulation.submit(SPANISH_ID, ConstructionSystem.build_order(_port.id))).is_empty()
	assert_int(_port.stock_of(Goods.GOLD)).is_less(5)
	assert_str(_simulation.submit(SPANISH_ID, ConstructionSystem.cancel_order(_port.id))).is_empty()
	assert_int(_port.stock_of(Goods.GOLD)).is_equal(5)
	assert_int(_port.stock_of(Goods.WOOD)).is_equal(0)


## Une réparation et des renforts se paient petit à petit : 1 or en couvre plusieurs d'un coup.
func test_small_payments_get_the_whole_worth_of_the_gold() -> void:
	_set_mint(_port, 1)
	_port.stockpile = {Goods.GOLD: 3}
	var ship: Ship = _state.ships[1]
	ship.hull = _balance.max_hull_of(ship) - _balance.repair_hull * 2.0
	assert_int(Cost.units(_balance.repair_price(ship))).is_equal(2)
	assert_str(_simulation.submit(SPANISH_ID, RepairSystem.repair_order([1]))).is_empty()
	_simulation.advance(_balance.repair_hull * 2.0 / _balance.paid_repair_per_second + 1.0)
	assert_float(ship.hull).is_equal(_balance.max_hull_of(ship))
	assert_int(_port.stock_of(Goods.GOLD)).is_equal(2)


func test_reinforcements_get_the_whole_worth_of_the_gold() -> void:
	_set_mint(_port, 1)
	_port.add_building(Building.FORT, Vector2(0, 20))
	_port.stockpile = {Goods.GOLD: 3}
	var unit: Soldiers = _state.add_soldiers(SPANISH_ID, Vector2(0, 26))
	unit.count = _balance.unit_size_of(unit) - 4
	assert_str(_simulation.submit(
		SPANISH_ID, LandCombatSystem.refill_order(unit.id)
	)).is_empty()
	_simulation.advance(Barracks.refill_time(_balance, _port) * 4.0 + 1.0)
	assert_int(unit.count).is_equal(_balance.unit_size_of(unit))
	assert_int(_port.stock_of(Goods.GOLD)).is_equal(1)


func test_a_workshop_and_the_mother_country_want_the_goods_themselves() -> void:
	_set_mint(_port, 3)
	_port.add_building(Building.DISTILLERY, Vector2(0, 20))
	_port.add_building(Building.TRADING_POST, Vector2(20, 0))
	_port.stockpile = {Goods.GOLD: 5}
	_simulation.advance(1.0)
	_port.commission = Commission.new()
	_port.commission.goods = Goods.FURS
	_port.commission.count = 2
	_port.commission.gold = 3
	assert_str(_simulation.submit(
		SPANISH_ID, TradingPostSystem.accept_order(_port.id)
	)).contains("2 fourrures")
	_simulation.advance(30.0)
	assert_int(_port.stock_of(Goods.GOLD)).is_equal(5)


func test_a_taken_mint_serves_its_new_owner_in_its_own_colony_only() -> void:
	_set_mint(_port, 1)
	var other: Port = _state.ports_of(FRENCH_ID)[0]
	_state.transfer_port(_port, FRENCH_ID)
	for port: Port in [_port, other]:
		port.stockpile = {Goods.GOLD: 5}
	assert_str(_simulation.submit(FRENCH_ID, ConstructionSystem.build_order(_port.id))).is_empty()
	assert_str(_simulation.submit(FRENCH_ID, ConstructionSystem.build_order(other.id))).contains("Il manque")


## Un chantier de plus, chaque fois à la même place.
func _build() -> String:
	if _port.has_building(Building.SHIPYARD):
		_port.remove_building(_port.buildings.find(Building.SHIPYARD))
	_state.worksites.clear()
	return _simulation.submit(SPANISH_ID, BuildingSystem.build_order(
		_port.id, Building.SHIPYARD, Vector2(0, 20)
	))


func _set_mint(port: Port, level: int) -> void:
	if port.has_building(Building.MINT):
		port.remove_building(port.buildings.find(Building.MINT))
	if level > 0:
		port.add_building(Building.MINT, port.position + Vector2(-20, 0))
		port.building_levels[port.buildings.find(Building.MINT)] = level
