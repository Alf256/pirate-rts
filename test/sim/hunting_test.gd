extends GdUnitTestSuite
## Chaque cargaison de fourrures prend un animal, qui revient plus tard.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const GAME: Vector2 = Vector2(30, 0)

var _balance: Balance
var _simulation: Simulation


func before_test() -> void:
	_balance = Balance.new()
	_balance.herd_size = 2
	_balance.max_stockpile = 20
	# Aucun retour pendant les premières récoltes.
	_balance.herd_return_time = _balance.harvest_time * 4.0
	var map := SeaMap.open_sea()
	map.deposits.append(Deposit.create(Goods.STONE, Vector2(0, 30)))
	map.deposits.append(Deposit.create(Goods.FURS, GAME))
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(0, 20), Vector2(1000, 20)],
		_balance.target_score, map, [Vector2.ZERO, Vector2(1000, 0)]
	), _balance)
	TestMaps.open_everything(_simulation)
	_port().stockpile.clear()
	for unit: Settlers in _simulation._state.settlers_of(_port()):
		unit.goods = Goods.FURS


func test_each_load_takes_an_animal_then_settlers_wait_for_one_to_return() -> void:
	assert_dict(_left(FRENCH_ID)).is_equal({1: 2})
	_simulation.advance(_balance.harvest_time / 2.0)
	assert_dict(_left(FRENCH_ID)).is_equal({1: 2})
	_simulation.advance(_balance.harvest_time / 2.0)
	assert_dict(_left(FRENCH_ID)).is_equal({1: 1})
	_simulation.advance(_balance.harvest_time * 2.0)
	assert_dict(_left(FRENCH_ID)).is_equal({1: 0})
	assert_int(_port().stock_of(Goods.FURS)).is_equal(2)
	assert_bool(_unit().is_travelling()).is_false()
	# Le premier animal pris est de retour.
	_simulation.advance(_balance.harvest_time * 2.0)
	assert_bool(_unit().is_travelling()).is_true()
	_simulation.advance(_balance.harvest_time)
	assert_int(_port().stock_of(Goods.FURS)).is_greater_equal(3)


func test_two_units_never_leave_for_the_same_animal() -> void:
	_balance.herd_size = 1
	var second: Settlers = _simulation._state.add_settlers(_port())
	second.goods = Goods.FURS
	_simulation.advance(1.0)
	assert_int(int(_unit().is_travelling()) + int(second.is_travelling())).is_equal(1)
	_simulation.advance(_balance.harvest_time * 2.0)
	assert_int(_port().stock_of(Goods.FURS)).is_equal(1)
	assert_dict(_left(FRENCH_ID)).is_equal({1: 0})


## Le gibier pris trahirait des colons que l'adversaire ne voit pas.
func test_an_opponent_only_knows_the_game_he_sees() -> void:
	assert_dict(_left(PIRATE_ID)).is_empty()
	for ship: Ship in _simulation._state.ships.values():
		if ship.owner_id == PIRATE_ID:
			ship.position = GAME + Vector2(0, 30)
	assert_dict(_left(PIRATE_ID)).is_equal({1: 2})


func _left(player_id: int) -> Dictionary:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict()).game_left


func _port() -> Port:
	return _simulation._state.ports.values()[0]


func _unit() -> Settlers:
	return _simulation._state.settlers_of(_port())[0]
