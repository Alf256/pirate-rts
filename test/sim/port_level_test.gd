extends GdUnitTestSuite
## Effets du niveau d'un port. Son amélioration est testée dans upgrade_test.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2

var _balance: Balance
var _simulation: Simulation


func before_test() -> void:
	_balance = TestBalance.endless_day(TestBalance.same_ships())
	# Assez de place pour construire dès le départ.
	_balance.tiers = [Balance.Tier.new(0, 2, 2)]
	_balance.ship_cost = {}  # Le prix est testé à part.
	_balance.ship_vision = 9000.0  # Le brouillard est testé à part.
	_simulation = _create(Vector2(0, 2000))


func test_a_port_does_not_grow_by_itself() -> void:
	_simulation.submit(PIRATE_ID, ConstructionSystem.build_order(_port(PIRATE_ID).id))
	for _cargo: int in 10:
		_port_state(_simulation, FRENCH_ID).stockpile.clear()
		_simulation.advance(_balance.harvest_time)
	assert_int(_port(FRENCH_ID).level).is_equal(1)
	assert_int(_port(PIRATE_ID).level).is_equal(1)


func test_each_level_enlarges_the_stock() -> void:
	for level: int in range(1, Balance.MAX_LEVEL + 1):
		_simulation = _create(Vector2(0, 2000))
		_port_state(_simulation, FRENCH_ID).level = level
		_simulation.advance(_balance.harvest_time * 8.0)
		var port: Port = _port(FRENCH_ID)
		assert_int(port.level).is_greater_equal(level)
		assert_int(port.stock_of(Goods.GOLD)).is_equal(_balance.stockpile_limit(port.level))
	assert_int(_balance.stockpile_limit(1)).is_equal(_balance.max_stockpile)
	assert_int(_balance.stockpile_limit(5)).is_equal(_balance.max_stockpile + 4)


func test_each_level_makes_the_cannons_stronger() -> void:
	_balance.port_gun_level = 1  # Un port neuf a déjà son canon, qui tire partout.
	_balance.port_cannon_arc = TAU
	var previous: float = 0.0
	for level: int in range(1, Balance.MAX_LEVEL + 1):
		_simulation = _create(Vector2(45, 0))
		_port_state(_simulation, FRENCH_ID).level = level
		_simulation.advance(Simulation.STEP)
		var damage: float = _balance.max_hull - _simulation.view_for(PIRATE_ID).ships[2].hull
		assert_float(damage).is_equal(_balance.port_cannon_damage_at(level))
		assert_float(damage).is_greater(previous)
		previous = damage


func test_an_enemy_sees_the_level() -> void:
	_port_state(_simulation, FRENCH_ID).level = 2
	var seen: PlayerView = PlayerView.from_dict(_simulation.view_for(PIRATE_ID).to_dict())
	assert_int(seen.ports[_port(FRENCH_ID).id].level).is_equal(2)


func _port_state(simulation: Simulation, player_id: int) -> Port:
	return simulation._state.ports[simulation.view_for(player_id).own_ports()[0].id]


## Le port tel que son propriétaire le voit.
func _port(player_id: int) -> Port:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict()).own_ports()[0]


func _create(pirate_ship: Vector2) -> Simulation:
	var simulation := Simulation.new(
		MatchConfig.create(
			[Faction.FRENCH, Faction.PIRATE],
			[Vector2(600, 0), pirate_ship],
			_balance.target_score,
			TestMaps.open_sea_with([Goods.GOLD], [Vector2.ZERO]),
			[Vector2.ZERO, Vector2(0, 900)]
		),
		_balance
	)
	TestMaps.open_everything(simulation)
	return simulation
