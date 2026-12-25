extends GdUnitTestSuite
## Expérience et niveaux des ports.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2

var _balance: Balance
var _simulation: Simulation


func before_test() -> void:
	_balance = Balance.new()
	# Assez de place pour construire dès le départ.
	_balance.tiers = [Balance.Tier.new(0, 2, 2)]
	_balance.ship_cost = {}  # Le prix est testé à part.
	_balance.ship_vision = 9000.0  # Le brouillard est testé à part.
	_simulation = _create(Vector2(0, 2000))


func test_a_merchant_port_learns_from_each_cargo_it_produces() -> void:
	_simulation.advance(_balance.harvest_time)
	assert_int(_port(FRENCH_ID).experience).is_equal(1)
	assert_int(_port(FRENCH_ID).level).is_equal(1)
	_produce(_balance.port_level_experience[0] - 1)
	assert_int(_port(FRENCH_ID).level).is_equal(2)
	_produce(_balance.port_level_experience[1] - _balance.port_level_experience[0])
	assert_int(_port(FRENCH_ID).level).is_equal(3)


func test_each_level_enlarges_the_stock() -> void:
	for level: int in [1, 2, 3]:
		_simulation = _create(Vector2(0, 2000))
		_give_level(_simulation, FRENCH_ID, level)
		_simulation.advance(_balance.harvest_time * 8.0)
		# Un port sans export peut encore monter de niveau en remplissant son stock.
		var port: Port = _port(FRENCH_ID)
		assert_int(port.level).is_greater_equal(level)
		assert_int(port.stock_of(Goods.GOLD)).is_equal(_balance.stockpile_limit(port.level))
	assert_int(_balance.stockpile_limit(1)).is_equal(_balance.max_stockpile)
	assert_int(_balance.stockpile_limit(3)).is_greater(_balance.stockpile_limit(2))
	assert_int(_balance.stockpile_limit(2)).is_greater(_balance.stockpile_limit(1))


func test_each_level_makes_the_cannons_stronger() -> void:
	var previous: float = 0.0
	for level: int in [1, 2, 3]:
		_simulation = _create(Vector2(45, 0))
		_give_level(_simulation, FRENCH_ID, level)
		_simulation.advance(Simulation.STEP)
		var damage: float = _balance.max_hull - _simulation.view_for(PIRATE_ID).ships[2].hull
		assert_float(damage).is_equal(_balance.port_cannon_damage_at(level))
		assert_float(damage).is_greater(previous)
		previous = damage


func test_a_pirate_port_learns_from_each_ship_it_builds() -> void:
	_simulation.submit(PIRATE_ID, ConstructionSystem.build_order(_port(PIRATE_ID).id))
	_simulation.advance(_balance.ship_build_time - 1.0)
	assert_int(_port(PIRATE_ID).experience).is_equal(0)
	_simulation.advance(2.0)
	assert_int(_port(PIRATE_ID).experience).is_equal(1)


func test_a_merchant_port_learns_nothing_from_a_ship() -> void:
	_simulation.submit(FRENCH_ID, ConstructionSystem.build_order(_port(FRENCH_ID).id))
	_simulation.advance(_balance.ship_build_time + 1.0)
	assert_int(_simulation.view_for(FRENCH_ID).own_ships().size()).is_equal(2)
	assert_int(_port(FRENCH_ID).experience).is_equal(0)


func test_an_enemy_sees_the_level_but_not_the_experience() -> void:
	_give_level(_simulation, FRENCH_ID, 2)
	var port_id: int = _port(FRENCH_ID).id
	var seen: Port = PlayerView.from_dict(
		_simulation.view_for(PIRATE_ID).to_dict()
	).ports[port_id]
	assert_int(seen.level).is_equal(2)
	assert_int(seen.experience).is_equal(0)


## Vide le stock à chaque fois, comme le feraient des navires.
func _produce(cargoes: int) -> void:
	for index: int in cargoes:
		_port_state(_simulation, FRENCH_ID).stockpile.clear()
		_simulation.advance(_balance.harvest_time)


func _give_level(simulation: Simulation, player_id: int, level: int) -> void:
	while _port_state(simulation, player_id).level < level:
		_port_state(simulation, player_id).gain_experience(_balance)


func _port_state(simulation: Simulation, player_id: int) -> Port:
	return simulation._state.ports[simulation.view_for(player_id).own_ports()[0].id]


## Le port tel que son propriétaire le voit.
func _port(player_id: int) -> Port:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict()).own_ports()[0]


func _create(pirate_ship: Vector2) -> Simulation:
	return Simulation.new(
		MatchConfig.create(
			[Faction.FRENCH, Faction.PIRATE],
			[Vector2(600, 0), pirate_ship],
			_balance.target_score,
			TestMaps.open_sea_with([Goods.GOLD], [Vector2.ZERO]),
			[Vector2.ZERO, Vector2(0, 900)]
		),
		_balance
	)
