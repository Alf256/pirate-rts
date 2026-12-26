extends GdUnitTestSuite
## Un joueur qui ne peut plus bâtir de scierie ramasse du bois flotté.

const FRENCH_ID: int = 1
const PLACE: Vector2 = Vector2(18, 18)

var _balance: Balance
var _simulation: Simulation
var _port: Port


func before_test() -> void:
	_balance = Balance.new()
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH], [Vector2(0, -160)], 1000, SeaMap.open_sea(), [Vector2.ZERO]
	), _balance)
	_port = _simulation._state.ports.values()[0]
	_port.stockpile = {}


func test_a_player_without_wood_picks_up_enough_for_a_sawmill() -> void:
	_simulation.advance(_balance.driftwood_time - 1.0)
	assert_int(_port.stock_of(Goods.WOOD)).is_equal(0)
	_simulation.advance(2.0)
	assert_int(_port.stock_of(Goods.WOOD)).is_equal(1)
	_simulation.advance(_balance.driftwood_time * 5.0)
	assert_int(_port.stock_of(Goods.WOOD)).is_equal(_balance.sawmill_cost[Goods.WOOD])


func test_a_sawmill_or_enough_wood_makes_it_useless() -> void:
	_port.add_building(Building.SAWMILL, PLACE)
	_simulation.advance(_balance.driftwood_time * 2.0)
	assert_int(_port.stock_of(Goods.WOOD)).is_equal(0)
	_port.remove_building(0)
	_port.stockpile = {Goods.WOOD: 2}
	_simulation.advance(_balance.driftwood_time * 2.0)
	assert_int(_port.stock_of(Goods.WOOD)).is_equal(2)
	# Tout le temps recommence à compter quand il en manque.
	_port.stockpile = {}
	_simulation.advance(_balance.driftwood_time - 1.0)
	assert_int(_port.stock_of(Goods.WOOD)).is_equal(0)
