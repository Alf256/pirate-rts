extends GdUnitTestSuite
## La troupe de ouistitis des Indigènes : aux exploitations, aux chantiers, au dressage. Le
## joueur 1 est indigène, le 2 pirate.

const PORTS: Array[Vector2] = [Vector2(0, -300), Vector2(600, -300)]
const ISLANDER_ID: int = 1
const PIRATE_ID: int = 2

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _village: Port


func before_test() -> void:
	_start(Balance.new())


func test_a_match_starts_with_four_free_marmosets() -> void:
	assert_int(_troop().count).is_equal(4)
	assert_int(_free()).is_equal(4)
	assert_int(_state.players[PIRATE_ID].troop.count).is_equal(0)


func test_a_new_exploitation_waits_for_its_marmosets_and_says_so() -> void:
	var cart: FarmCart = _open(Goods.FOOD)
	assert_array(_events(TroopSystem.NEEDED)).has_size(1)
	_simulation.advance(20.0)
	assert_bool(cart.is_loading).is_false()
	assert_int(Happiness.workplaces(
		_balance, _state.time, _state.farm_carts, ISLANDER_ID
	)).is_equal(0)
	assert_str(_assign(cart)).is_empty()
	_simulation.advance(1.0)
	assert_bool(cart.is_loading).is_true()
	assert_array(_events(TroopSystem.NEEDED)).is_empty()


func test_two_marmosets_work_at_the_usual_pace_one_at_half_and_four_at_double() -> void:
	var usual: float = _balance.whole_loading_time(Goods.FOOD)
	for hands: int in [1, 2, 4]:
		_start(Balance.new())
		var cart: FarmCart = _open(Goods.FOOD)
		for _marmoset: int in hands:
			assert_str(_assign(cart)).is_empty()
		_simulation.advance(0.1)
		var trip: float = 2.0 * RoadSystem.length_of(cart.road) / _balance.cart_speed
		assert_float(cart.loading_time + trip).is_equal_approx(usual * 2.0 / hands, 0.5)


func test_a_load_already_begun_follows_the_marmosets_that_come_and_go() -> void:
	var cart: FarmCart = _open(Goods.FOOD)
	_assign(cart)
	_assign(cart)
	_simulation.advance(10.0)
	var left: float = cart.time_left
	_assign(cart)
	_assign(cart)
	_simulation.advance(0.1)
	assert_float(cart.time_left).is_equal_approx(left / 2.0, 0.5)
	for _marmoset: int in 4:
		assert_str(_simulation.submit(ISLANDER_ID, TroopSystem.recall_order(cart.id))).is_empty()
	left = cart.time_left
	_simulation.advance(5.0)
	assert_float(cart.time_left).is_equal(left)
	assert_int(_free()).is_equal(4)


func test_every_refused_assignment_says_why() -> void:
	var cart: FarmCart = _open(Goods.FOOD)
	assert_str(_simulation.submit(PIRATE_ID, TroopSystem.assign_order(cart.id))).contains("pas à vous")
	assert_str(_simulation.submit(
		ISLANDER_ID, TroopSystem.recall_order(cart.id)
	)).contains("Aucun ouistiti")
	for _marmoset: int in 4:
		_assign(cart)
	assert_str(_assign(_open(Goods.STONE))).is_equal(Troop.NO_FREE)
	_troop().count = 5
	assert_str(_assign(cart)).contains("4 ouistitis au plus")


func test_a_pirate_crew_needs_no_marmoset() -> void:
	var port: Port = _state.ports_of(PIRATE_ID)[0]
	port.opened = [Goods.FOOD]
	_simulation.advance(1.0)
	var cart: FarmCart = _state.farm_cart_for(port, Goods.FOOD)
	assert_bool(cart.is_loading).is_true()
	assert_str(_simulation.submit(PIRATE_ID, TroopSystem.assign_order(cart.id))).is_not_empty()


func test_free_marmosets_share_the_worksites() -> void:
	var first: Worksite = _begin_works(5)
	_simulation.advance(1.0)
	assert_float(first.work_done).is_equal_approx(2.0, 0.2)
	var second: Worksite = _begin_works(6)
	_simulation.advance(1.0)
	assert_float(second.work_done).is_equal_approx(1.0, 0.2)
	_troop().count = 0
	var before: float = first.work_done
	_simulation.advance(2.0)
	assert_float(first.work_done).is_equal(before)
	assert_bool(first.is_working).is_false()


func test_a_worksite_without_deliveries_leaves_them_to_the_others() -> void:
	var first: Worksite = _begin_works(5)
	var second: Worksite = _begin_works(6)
	second.price = {Goods.WOOD: 2}
	_state.site_carts.clear()
	_village.cart_wait = 1000.0
	_simulation.advance(1.0)
	assert_float(first.work_done).is_equal_approx(2.0, 0.2)
	assert_float(second.work_done).is_equal(0.0)


func test_a_training_camp_gives_a_marmoset_for_food_and_no_furs() -> void:
	_village.opened = [Goods.FURS]
	_village.stockpile = {Goods.FOOD: 1}
	_simulation.advance(1.0)
	assert_object(_state.farm_cart_for(_village, Goods.FURS)).is_null()
	assert_int(_village.stock_of(Goods.FOOD)).is_equal(0)
	_simulation.advance(_balance.training_time - 2.0)
	assert_int(_troop().count).is_equal(4)
	_simulation.advance(2.0)
	assert_int(_troop().count).is_equal(5)
	assert_array(_events(TroopSystem.TRAINED)).has_size(1)
	# Plus de nourriture : rien ne commence.
	_simulation.advance(5.0)
	assert_float(_village.training_time_left).is_equal(0.0)
	assert_int(_village.stock_of(Goods.FURS)).is_equal(0)
	assert_dict(_state.hunted).is_empty()


func test_the_camp_level_sets_how_many_there_can_be() -> void:
	var ports: Array[Port] = [_village]
	assert_int(Troop.limit(_balance, ports)).is_equal(4)
	_village.opened = [Goods.FURS]
	assert_int(Troop.limit(_balance, ports)).is_equal(8)
	_village.opened_levels[Goods.FURS] = 5
	assert_int(Troop.limit(_balance, ports)).is_equal(24)
	_village.opened_levels[Goods.FURS] = 1
	_village.stockpile = {Goods.FOOD: 5}
	# Ceux d'un dresseur comptent aussi.
	_troop().count = 6
	_state.add_soldiers(ISLANDER_ID, Vector2(0, -330), SoldiersWeapon.MARMOSETS)
	_simulation.advance(1.0)
	assert_float(_village.training_time_left).is_equal(0.0)
	_troop().count = 5
	_simulation.advance(1.0)
	assert_float(_village.training_time_left).is_greater(0.0)


func test_only_the_training_camp_improves() -> void:
	_village.opened = [Goods.FURS, Goods.FOOD]
	_village.stockpile = {Goods.WOOD: 20, Goods.FOOD: 20, Goods.STONE: 20}
	assert_str(_simulation.submit(
		ISLANDER_ID, UpgradeSystem.exploitation_order(_village.id, Goods.FOOD)
	)).is_equal(UpgradeSystem.PLAIN)
	assert_str(_simulation.submit(
		ISLANDER_ID, UpgradeSystem.exploitation_order(_village.id, Goods.FURS)
	)).is_empty()
	TestMaps.finish_works(_simulation)
	assert_int(_village.opened_level(Goods.FURS)).is_equal(2)


func test_a_taken_camp_hunts_and_frees_the_marmosets() -> void:
	var cart: FarmCart = _open(Goods.FOOD)
	_assign(cart)
	_village.opened.append(Goods.FURS)
	_village.stockpile = {Goods.FOOD: 1}
	_simulation.advance(1.0)
	_state.players[PIRATE_ID].faction = Faction.FRENCH
	_state.transfer_port(_village, PIRATE_ID)
	_simulation.advance(1.0)
	assert_float(_village.training_time_left).is_equal(0.0)
	assert_object(_state.farm_cart_for(_village, Goods.FURS)).is_not_null()
	assert_int(_free()).is_equal(4)


func test_a_trainer_takes_two_free_marmosets() -> void:
	_village.stockpile = {Goods.FOOD: 2}
	_village.happiness.points = 10
	var order: Order = SoldiersSystem.recruit_special_order(_village.id)
	_troop().count = 1
	assert_str(_simulation.submit(ISLANDER_ID, order)).contains("2 ouistitis libres")
	_troop().count = 4
	assert_str(_simulation.submit(ISLANDER_ID, order)).is_empty()
	_simulation.advance(0.1)
	assert_int(_free()).is_equal(2)
	assert_int(_troop().total(_state.soldiers, _state.marmosets, ISLANDER_ID)).is_equal(4)


func test_only_its_owner_knows_the_troop() -> void:
	var cart: FarmCart = _open(Goods.FOOD)
	_assign(cart)
	var own: PlayerView = _received(ISLANDER_ID)
	assert_int(own.free_marmosets()).is_equal(3)
	assert_int(own.farm_cart_for(_village, Goods.FOOD).hands).is_equal(1)
	assert_bool(own.ports[_village.id].trains_marmosets).is_true()
	var foe: PlayerView = _received(PIRATE_ID)
	assert_int(foe.players[ISLANDER_ID].troop.count).is_equal(0)
	assert_bool(foe.ports[_village.id].trains_marmosets).is_false()
	for seen: FarmCart in foe.farm_carts.values():
		assert_int(seen.hands).is_equal(0)


func test_furs_are_neither_offered_nor_asked() -> void:
	assert_array(_village.offered_goods()).not_contains([Goods.FURS])
	assert_bool(Goods.can_obtain(Faction.ISLANDER, Goods.FURS)).is_false()
	assert_dict(Cost.for_faction(
		_balance.warehouse_cost, Faction.ISLANDER
	)).is_equal({Goods.WOOD: 2})


func test_a_trial_match_trains_three_times_faster() -> void:
	assert_float(Balance.trial().training_time).is_equal(
		Balance.new().training_time / Balance.TRIAL_SPEED
	)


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
	_village = _state.ports_of(ISLANDER_ID)[0]


## Bâtit cette exploitation et rend sa charrette.
func _open(goods: int) -> FarmCart:
	_village.opened.append(goods)
	_simulation.advance(0.1)
	return _state.farm_cart_for(_village, goods)


func _assign(cart: FarmCart) -> String:
	return _simulation.submit(ISLANDER_ID, TroopSystem.assign_order(cart.id))


func _begin_works(rank: int) -> Worksite:
	return TestMaps.start_works(
		_state, _village, Worksite.Kind.BUILDING, TestMaps.building_place(PORTS[0], rank),
		Building.WAREHOUSE
	)


func _troop() -> Troop:
	return _state.players[ISLANDER_ID].troop


func _free() -> int:
	return _troop().free(_state.farm_carts, ISLANDER_ID)


func _events(type: StringName) -> Array:
	return _simulation.take_events(ISLANDER_ID).filter(
		func(event: MatchEvent) -> bool: return event.type == type
	)


## La vue telle qu'elle arrive chez le joueur.
func _received(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())
