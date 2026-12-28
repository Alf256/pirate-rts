extends GdUnitTestSuite
## Le bonheur des Indigènes : sa montée, ce qui la freine, et comment il se paie.

const PORTS: Array[Vector2] = [Vector2(0, -300), Vector2(600, -300)]
const ISLANDER_ID: int = 1
const PIRATE_ID: int = 2

var _balance: Balance
var _simulation: Simulation
var _state: Match


func before_test() -> void:
	_start(Balance.new())


func test_happiness_rises_alone_twice_a_minute() -> void:
	_simulation.advance(120.0)
	assert_int(_happiness().points).is_equal(4)
	assert_int(_state.players[PIRATE_ID].happiness.points).is_equal(0)


func test_each_exploitation_at_work_adds_ten_seconds() -> void:
	_port().opened = [Goods.FOOD, Goods.STONE, Goods.FURS]
	_man_everything()
	# Le camp de dressage n'est pas une exploitation.
	assert_int(_workplaces()).is_equal(2)
	_happiness().waited = 0.0
	_simulation.advance(49.0)
	assert_int(_happiness().points).is_equal(0)
	_simulation.advance(1.2)
	assert_int(_happiness().points).is_equal(1)


func test_exploitations_asleep_or_blocked_do_not_count() -> void:
	_port().opened = [Goods.FOOD, Goods.STONE]
	_man_everything()
	_state.time = _balance.day_duration + 1.0
	assert_int(_workplaces()).is_equal(0)
	_state.time = 1.0
	assert_int(_workplaces()).is_equal(2)
	var cart: FarmCart = _state.farm_cart_for(_port(), Goods.FOOD)
	cart.is_loading = false
	cart.is_short = true
	assert_int(_workplaces()).is_equal(1)


func test_works_stop_the_count_once_and_it_goes_on_after() -> void:
	_simulation.advance(20.0)
	var sites: Array[Worksite] = []
	for rank: int in 2:
		sites.append(TestMaps.start_works(
			_state, _port(), Worksite.Kind.BUILDING, TestMaps.building_place(PORTS[0], rank + 5),
			Building.WAREHOUSE
		))
	_simulation.advance(20.0)
	assert_int(_happiness().points).is_equal(0)
	assert_float(_happiness().waited).is_equal_approx(20.0, 0.3)
	_state.worksites.erase(sites[0].id)
	_simulation.advance(10.0)
	assert_float(_happiness().waited).is_equal_approx(20.0, 0.3)
	_state.worksites.erase(sites[1].id)
	_simulation.advance(10.5)
	assert_int(_happiness().points).is_equal(1)


func test_only_its_owner_knows_it() -> void:
	_happiness().points = 7
	var own: PlayerView = _received(ISLANDER_ID)
	assert_int(own.players[ISLANDER_ID].happiness.points).is_equal(7)
	assert_int(own.own_ports()[0].stock_of(Goods.HAPPINESS)).is_equal(7)
	var foe: PlayerView = _received(PIRATE_ID)
	assert_int(foe.players[ISLANDER_ID].happiness.points).is_equal(0)
	for port: Port in foe.ports.values():
		assert_int(port.stock_of(Goods.HAPPINESS)).is_equal(0)


func test_every_village_pays_from_the_same_happiness() -> void:
	var second: Port = _state.add_port(ISLANDER_ID, Vector2(0, 300))
	_happiness().points = 3
	var price: Dictionary[int, int] = {Goods.HAPPINESS: 2}
	assert_str(Cost.refusal(_balance, second, price)).is_empty()
	var paid: Dictionary[int, int] = Cost.pay(_balance, second, price)
	assert_int(_port().stock_of(Goods.HAPPINESS)).is_equal(1)
	assert_str(Cost.refusal(_balance, _port(), price)).is_equal("Il manque 1 bonheur")
	Cost.give_back(second, paid)
	assert_int(_happiness().points).is_equal(3)


func test_a_ship_priced_in_happiness_is_paid_and_refunded() -> void:
	_balance.ship_cost = {Goods.HAPPINESS: 2}
	_happiness().points = 2
	assert_str(_simulation.submit(
		ISLANDER_ID, ConstructionSystem.build_order(_port().id)
	)).is_empty()
	assert_int(_happiness().points).is_equal(0)
	_simulation.submit(ISLANDER_ID, ConstructionSystem.cancel_order(_port().id))
	assert_int(_happiness().points).is_equal(2)


func test_no_cart_carries_happiness_to_a_worksite() -> void:
	_happiness().points = 4
	var site: Worksite = Worksite.create(
		Worksite.Kind.BUILDING, TestMaps.building_place(PORTS[0], 5), 30.0
	)
	site.building = Building.WAREHOUSE
	WorksiteSystem.start(_state, _port(), site, {Goods.HAPPINESS: 4})
	assert_dict(site.awaited()).is_empty()
	assert_int(_happiness().points).is_equal(0)


func test_a_captured_village_brings_no_happiness() -> void:
	_happiness().points = 5
	var village: Port = _port()
	_state.transfer_port(village, PIRATE_ID)
	assert_int(village.stock_of(Goods.HAPPINESS)).is_equal(0)
	assert_int(_happiness().points).is_equal(5)


func test_happiness_never_enters_a_hold() -> void:
	_happiness().points = 5
	var ship: Ship = _state.ships.values().filter(
		func(one: Ship) -> bool: return one.owner_id == ISLANDER_ID
	)[0]
	ship.position = PORTS[0]
	ship.exchange_port_id = _port().id
	assert_str(_simulation.submit(ISLANDER_ID, ExchangeSystem.take_order(
		ship.id, _port().id, Goods.HAPPINESS
	))).is_not_empty()


func test_a_trial_match_goes_three_times_faster() -> void:
	_start(Balance.trial())
	var before: int = _happiness().points
	assert_int(before).is_equal(Balance.TRIAL_RESERVE)
	_simulation.advance(40.5)
	assert_int(_happiness().points - before).is_equal(4)


func _start(balance: Balance) -> void:
	_balance = balance
	var ships: Array[Vector2] = []
	for port: Vector2 in PORTS:
		ships.append(port + Vector2(60, 0))
	var goods: Array[int] = [Goods.WOOD, Goods.FOOD, Goods.STONE, Goods.FURS]
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.ISLANDER, Faction.PIRATE], ships, 5000,
		TestMaps.open_sea_with(goods, PORTS), PORTS
	), _balance)
	_state = _simulation._state


func _port() -> Port:
	return _state.ports_of(ISLANDER_ID)[0]


func _happiness() -> Happiness:
	return _state.players[ISLANDER_ID].happiness


## Un ouistiti dans chaque exploitation.
func _man_everything() -> void:
	_simulation.advance(0.1)
	for cart: FarmCart in _state.farm_carts.values():
		_simulation.submit(ISLANDER_ID, TroopSystem.assign_order(cart.id))
	_simulation.advance(0.9)


func _workplaces() -> int:
	return Happiness.workplaces(_balance, _state.time, _state.farm_carts, ISLANDER_ID)


## La vue telle qu'elle arrive chez le joueur.
func _received(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())
