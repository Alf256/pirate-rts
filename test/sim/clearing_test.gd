extends GdUnitTestSuite
## Défrichage : les colons coupent les arbres pour gagner du bois et de la place.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2

var _balance: Balance
var _simulation: Simulation


func before_test() -> void:
	_balance = Balance.new()
	_balance.ship_vision = 5000.0  # Le brouillard est testé à part.
	_balance.starting_stockpile = 0
	var ports: Array[Vector2] = [Vector2.ZERO, Vector2(1000, 0)]
	_simulation = Simulation.new(
		MatchConfig.create(
			[Faction.FRENCH, Faction.PIRATE], [Vector2(-600, 0), Vector2(600, 0)],
			_balance.target_score, TestMaps.open_sea_with([Goods.GOLD], ports), ports
		),
		_balance
	)


func test_clearing_takes_a_unit_away_from_harvest_then_gives_wood_and_a_plot() -> void:
	_simulation.advance(10.0)
	assert_str(_clear(FRENCH_ID)).is_empty()
	var trip: float = _unit(FRENCH_ID).time_left
	_simulation.advance(trip + _balance.clearing_time - 1.0)
	assert_int(_port(FRENCH_ID).stock_of(Goods.WOOD)).is_equal(0)
	assert_int(_free_plots()).is_equal(0)
	assert_bool(_unit(FRENCH_ID).is_travelling()).is_false()
	_simulation.advance(2.0)
	assert_int(_port(FRENCH_ID).stock_of(Goods.WOOD)).is_equal(_balance.clearing_wood)
	assert_int(_free_plots()).is_equal(1)
	assert_bool(_unit(FRENCH_ID).is_travelling()).is_true()


func test_a_building_needs_a_plot_and_takes_it() -> void:
	_simulation._state.ports[_port(FRENCH_ID).id].stockpile = {
		Goods.WOOD: 9, Goods.GOLD: 9, Goods.FURS: 9,
	}
	assert_str(_build(Building.TOWER)).contains("défricher")
	_clear(FRENCH_ID)
	_finish(FRENCH_ID)
	assert_str(_build(Building.TOWER)).is_empty()
	assert_int(_free_plots()).is_equal(0)
	_simulation.advance(_unit(FRENCH_ID).time_left + _balance.building_time + 1.0)
	assert_bool(_port(FRENCH_ID).has_building(Building.TOWER)).is_true()
	assert_int(_free_plots()).is_equal(0)
	assert_str(_build(Building.WAREHOUSE)).contains("défricher")


func test_two_units_cannot_use_the_same_plot() -> void:
	var port: Port = _simulation._state.ports[_port(FRENCH_ID).id]
	port.stockpile = {Goods.WOOD: 9, Goods.GOLD: 9, Goods.FURS: 9}
	port.cleared_plots = 1
	var second: Settlers = _simulation._state.add_settlers(port)
	assert_str(_build(Building.TOWER)).is_empty()
	assert_str(_simulation.submit(
		FRENCH_ID, BuildingSystem.build_order(second.id, Building.WAREHOUSE)
	)).contains("défricher")


func test_wood_never_overflows_the_stock() -> void:
	var port: Port = _simulation._state.ports[_port(FRENCH_ID).id]
	port.stockpile[Goods.WOOD] = port.stockpile_limit(_balance)
	_clear(FRENCH_ID)
	_finish(FRENCH_ID)
	assert_int(_port(FRENCH_ID).stock_of(Goods.WOOD)).is_equal(port.stockpile_limit(_balance))
	assert_int(_free_plots()).is_equal(1)


func test_a_port_runs_out_of_land_and_busy_units_are_refused() -> void:
	assert_str(_clear(FRENCH_ID)).is_empty()
	assert_str(_clear(FRENCH_ID)).contains("travaillent déjà")
	assert_str(_simulation.submit(
		PIRATE_ID, ClearingSystem.clear_order(_unit(FRENCH_ID).id)
	)).contains("pas à vous")
	var port: Port = _simulation._state.ports[_port(FRENCH_ID).id]
	port.cleared_plots = _balance.max_plots() - 1
	# Le terrain en cours compte déjà.
	var second: Settlers = _simulation._state.add_settlers(port)
	assert_str(_simulation.submit(
		FRENCH_ID, ClearingSystem.clear_order(second.id)
	)).contains("plus rien à défricher")


func test_pirates_clear_land_too() -> void:
	assert_str(_clear(PIRATE_ID)).is_empty()
	_finish(PIRATE_ID)
	assert_int(_port(PIRATE_ID).stock_of(Goods.WOOD)).is_equal(_balance.clearing_wood)


func test_everyone_sees_the_cleared_land_but_only_its_owner_sees_the_work() -> void:
	var port_id: int = _port(FRENCH_ID).id
	var unit_id: int = _unit(FRENCH_ID).id
	_clear(FRENCH_ID)
	_simulation.advance(1.0)
	assert_int(_view(PIRATE_ID).ports[port_id].cleared_plots).is_equal(0)
	if _view(PIRATE_ID).settlers.has(unit_id):
		assert_bool(_view(PIRATE_ID).settlers[unit_id].is_clearing()).is_false()
	_finish(FRENCH_ID)
	assert_int(_view(PIRATE_ID).ports[port_id].cleared_plots).is_equal(1)


func _clear(player_id: int) -> String:
	return _simulation.submit(player_id, ClearingSystem.clear_order(_unit(player_id).id))


func _build(building: int) -> String:
	return _simulation.submit(
		FRENCH_ID, BuildingSystem.build_order(_unit(FRENCH_ID).id, building)
	)


## Avance jusqu'à la fin du travail, trajet en cours compris.
func _finish(player_id: int) -> void:
	_simulation.advance(_unit(player_id).time_left + _balance.clearing_time + 1.0)


func _free_plots() -> int:
	var port: Port = _port(FRENCH_ID)
	return port.free_plots(_view(FRENCH_ID).settlers_of(port.id))


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())


func _port(player_id: int) -> Port:
	return _view(player_id).own_ports()[0]


func _unit(player_id: int) -> Settlers:
	return _view(player_id).settlers_of(_port(player_id).id)[0]
