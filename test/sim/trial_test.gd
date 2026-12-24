extends GdUnitTestSuite
## Partie d'essai : attentes divisées et réserves pleines. Le joueur 1 est
## français, le 2 pirate.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2

var _balance: Balance
var _simulation: Simulation


func before_test() -> void:
	_balance = Balance.trial()
	_simulation = _create(_balance)


func test_waits_are_divided_by_three_but_fights_are_not() -> void:
	var usual := Balance.new()
	assert_float(_balance.harvest_time).is_equal(usual.harvest_time / 3.0)
	assert_float(_balance.building_time).is_equal(usual.building_time / 3.0)
	assert_float(_balance.ship_build_time).is_equal(usual.ship_build_time / 3.0)
	assert_float(_balance.voyage_time).is_equal(usual.voyage_time / 3.0)
	assert_float(_balance.broadside_reload_time).is_equal(usual.broadside_reload_time)


func test_ports_start_full_of_what_their_faction_can_harvest() -> void:
	var french: Port = _port(_simulation, FRENCH_ID)
	for goods: int in Goods.ALL:
		assert_int(french.stock_of(goods)).is_equal(Balance.TRIAL_RESERVE)
	assert_int(french.stockpile_limit(_balance)).is_greater(Balance.TRIAL_RESERVE)
	var pirate: Port = _port(_simulation, PIRATE_ID)
	assert_int(pirate.stock_of(Goods.WOOD)).is_equal(Balance.TRIAL_RESERVE)
	assert_int(pirate.stock_of(Goods.GOLD)).is_equal(0)


func test_every_building_can_be_built_at_once_without_clearing() -> void:
	for owner_id: int in [FRENCH_ID, PIRATE_ID]:
		for building: int in Building.ALL:
			for copy: int in _balance.building_limit(building):
				var port: Port = _port(_simulation, owner_id)
				var unit: Settlers = _simulation.view_for(owner_id).settlers_of(port.id)[0]
				assert_str(_simulation.submit(
					owner_id, BuildingSystem.build_order(unit.id, building)
				)).is_empty()
				# Le trajet commencé se termine d'abord.
				_simulation.advance(_balance.harvest_time + _balance.building_time + 1.0)
				assert_int(
					_port(_simulation, owner_id).buildings.count(building)
				).is_equal(copy + 1)


func test_an_ordinary_match_does_not_change() -> void:
	var ordinary: Simulation = _create(Balance.new())
	var port: Port = _port(ordinary, FRENCH_ID)
	assert_int(port.cleared_plots).is_equal(0)
	assert_int(port.stock_of(Goods.WOOD)).is_equal(0)
	assert_bool(ordinary.view_for(FRENCH_ID).is_trial).is_false()


func test_players_are_told_so_that_they_see_the_right_durations() -> void:
	var view: PlayerView = PlayerView.from_dict(_simulation.view_for(FRENCH_ID).to_dict())
	assert_bool(view.is_trial).is_true()
	assert_float(view.balance().building_time).is_equal(_balance.building_time)


func _create(balance: Balance) -> Simulation:
	var map: SeaMap = CaribbeanMap.create()
	return Simulation.new(
		MatchConfig.create(
			[Faction.FRENCH, Faction.PIRATE],
			[map.start_positions[0], map.start_positions[2]],
			1000, map,
			[map.start_ports[0], map.start_ports[2]]
		),
		balance
	)


func _port(simulation: Simulation, owner_id: int) -> Port:
	return simulation.view_for(owner_id).own_ports()[0]
