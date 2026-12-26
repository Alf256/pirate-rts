extends GdUnitTestSuite
## Raffinage. Le joueur 1 est français, le 2 pirate, loin l'un de l'autre. Le trajet des
## porteurs est testé à part : ici, il ne prend presque pas de temps.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const PLACE: Vector2 = Vector2(15, 0)
const REFINERIES: Array[int] = [
	Building.DISTILLERY, Building.CLOTH_WORKSHOP, Building.POWDER_MILL,
]

var _balance: Balance
var _simulation: Simulation


func before_test() -> void:
	_create(TestBalance.free_wood())


func test_each_building_turns_the_stock_of_its_port_into_its_product() -> void:
	for player_id: int in [FRENCH_ID, PIRATE_ID]:
		var faction: int = [Faction.FRENCH, Faction.PIRATE][player_id - 1]
		for building: int in REFINERIES:
			_create(TestBalance.free_wood())
			var product: int = Building.PRODUCTS[building]
			var recipe: Dictionary[int, int] = _balance.recipe(product, faction)
			_equip(player_id, building, recipe)
			_simulation.advance(_balance.refining_time[0] - 1.0)
			assert_int(_port(player_id).stock_of(product)).is_equal(0)
			_simulation.advance(1.5)
			assert_int(_port(player_id).stock_of(product)).is_equal(1)
			for goods: int in recipe:
				assert_int(_port(player_id).stock_of(goods)).is_equal(0)


func test_it_waits_for_what_is_missing_and_starts_again_alone() -> void:
	_equip(FRENCH_ID, Building.DISTILLERY, {Goods.FOOD: 1})
	_simulation.advance(_balance.refining_time[0] * 3.0)
	assert_int(_port(FRENCH_ID).stock_of(Goods.FOOD)).is_equal(1)
	assert_int(_port(FRENCH_ID).stock_of(Goods.RUM)).is_equal(0)
	_state_port(FRENCH_ID).add_goods(Goods.FOOD)
	_simulation.advance(_balance.refining_time[0] + 0.5)
	assert_int(_port(FRENCH_ID).stock_of(Goods.RUM)).is_equal(1)
	assert_int(_port(FRENCH_ID).stock_of(Goods.FOOD)).is_equal(0)


func test_it_waits_for_room_and_starts_again_alone() -> void:
	var limit: int = _balance.stockpile_limit(1)
	_equip(FRENCH_ID, Building.DISTILLERY, {Goods.FOOD: 2, Goods.RUM: limit})
	_simulation.advance(_balance.refining_time[0] * 2.0)
	assert_int(_port(FRENCH_ID).stock_of(Goods.RUM)).is_equal(limit)
	assert_int(_port(FRENCH_ID).stock_of(Goods.FOOD)).is_equal(2)
	_state_port(FRENCH_ID).take_goods(Goods.RUM)
	_simulation.advance(_balance.refining_time[0] + 0.5)
	assert_int(_port(FRENCH_ID).stock_of(Goods.RUM)).is_equal(limit)
	assert_int(_port(FRENCH_ID).stock_of(Goods.FOOD)).is_equal(0)


## Une dépense passe avant les ateliers qui n'ont pas commencé : rien ne devient négatif.
func test_two_buildings_and_a_purchase_share_a_stock_that_never_goes_negative() -> void:
	_balance.tiers = [Balance.Tier.new(0, 2, 2)]
	_balance.ship_cost = {Goods.WOOD: 2, Goods.FOOD: 1}
	_create(_balance)
	_equip(PIRATE_ID, Building.DISTILLERY, {Goods.FOOD: 3, Goods.WOOD: 2, Goods.STONE: 1})
	for building: int in [Building.CLOTH_WORKSHOP, Building.POWDER_MILL]:
		_state_port(PIRATE_ID).add_building(building, _port(PIRATE_ID).position - PLACE)
	assert_str(
		_simulation.submit(PIRATE_ID, ConstructionSystem.build_order(_port(PIRATE_ID).id))
	).is_empty()
	for _second: int in 200:
		_simulation.advance(1.0)
		for goods: int in Goods.ALL:
			assert_int(_state_port(PIRATE_ID).stock_of(goods)).is_greater_equal(0)
	# Il restait 2 nourritures pour deux ateliers, et plus de bois pour la poudre.
	assert_int(
		_port(PIRATE_ID).stock_of(Goods.RUM) + _port(PIRATE_ID).stock_of(Goods.CLOTH)
	).is_equal(1)
	assert_int(_port(PIRATE_ID).stock_of(Goods.GUNPOWDER)).is_equal(0)


func test_the_player_pauses_and_resumes_it() -> void:
	_equip(FRENCH_ID, Building.DISTILLERY, {Goods.FOOD: 2})
	var port_id: int = _port(FRENCH_ID).id
	_simulation.advance(_balance.refining_time[0] / 2.0)
	assert_str(_submit(FRENCH_ID, RefiningSystem.pause_order(port_id, Goods.RUM))).is_empty()
	_simulation.advance(_balance.refining_time[0] * 2.0)
	# Les ressources sont à l'atelier, le rhum attend.
	assert_int(_port(FRENCH_ID).stock_of(Goods.FOOD)).is_equal(0)
	assert_int(_port(FRENCH_ID).stock_of(Goods.RUM)).is_equal(0)
	assert_array(_port(FRENCH_ID).paused_products).contains_exactly([Goods.RUM])
	assert_str(_submit(FRENCH_ID, RefiningSystem.resume_order(port_id, Goods.RUM))).is_empty()
	# Il reprend où il en était.
	_simulation.advance(_balance.refining_time[0] / 2.0 + 0.5)
	assert_int(_port(FRENCH_ID).stock_of(Goods.RUM)).is_equal(1)

	assert_str(
		_submit(FRENCH_ID, RefiningSystem.pause_order(port_id, Goods.CLOTH))
	).contains("ne fabrique pas")
	assert_str(
		_submit(PIRATE_ID, RefiningSystem.pause_order(port_id, Goods.RUM))
	).contains("pas à vous")


func test_a_better_building_works_faster() -> void:
	_equip(FRENCH_ID, Building.DISTILLERY, {Goods.FOOD: 2})
	_state_port(FRENCH_ID).building_levels[0] = 3
	_simulation.advance(_balance.refining_time[2] + 0.5)
	assert_int(_port(FRENCH_ID).stock_of(Goods.RUM)).is_equal(1)


func test_only_the_owner_knows_what_is_being_made() -> void:
	_equip(FRENCH_ID, Building.DISTILLERY, {Goods.FOOD: 2})
	_simulation.advance(5.0)
	var port_id: int = _port(FRENCH_ID).id
	assert_float(_port(FRENCH_ID).refining[Goods.RUM]).is_less(_balance.refining_time[0])
	var seen: Port = PlayerView.from_dict(
		_simulation.view_for(PIRATE_ID).to_dict()
	).ports[port_id]
	assert_array(seen.buildings).contains_exactly([Building.DISTILLERY])
	assert_dict(seen.refining).is_empty()


func test_a_distillery_offers_rum_that_pirates_need_not_steal() -> void:
	_equip(FRENCH_ID, Building.DISTILLERY, {})
	assert_array(_port(FRENCH_ID).offered_goods()).contains([Goods.RUM])
	assert_bool(Goods.can_obtain(Faction.PIRATE, Goods.RUM)).is_true()
	assert_bool(Goods.can_harvest(Faction.PIRATE, Goods.RUM)).is_false()


## Prix et recettes ne demandent rien qu'un camp devrait voler.
func test_every_faction_can_obtain_what_it_has_to_pay() -> void:
	for faction: int in [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]:
		for product: int in Building.PRODUCTS.values():
			for goods: int in _balance.recipe(product, faction):
				assert_bool(Goods.can_harvest(faction, goods)).is_true()
		for building: int in Building.of_faction(faction):
			var costs: Array[Dictionary] = [
				_balance.building_cost(building), _balance.upgrade_cost(building, 1),
				_balance.upgrade_cost(building, 2),
			]
			for cost: Dictionary[int, int] in costs:
				for goods: int in Cost.for_faction(cost, faction):
					assert_bool(
						Goods.can_harvest(faction, goods) or goods in Building.PRODUCTS.values()
					).is_true()


func test_a_trial_match_refines_three_times_faster() -> void:
	_create(Balance.trial())
	_equip(FRENCH_ID, Building.DISTILLERY, {Goods.FOOD: 2})
	_simulation.advance(Balance.new().refining_time[0] / 3.0 + 0.5)
	assert_int(_port(FRENCH_ID).stock_of(Goods.RUM)).is_equal(1)


func _create(balance: Balance) -> void:
	_balance = TestBalance.endless_day(balance)
	_balance.cart_speed = 1000.0
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(-600, 0), Vector2(600, 900)],
		1000, SeaMap.open_sea(), [Vector2.ZERO, Vector2(1000, 0)]
	), _balance)


func _equip(player_id: int, building: int, stock: Dictionary[int, int]) -> void:
	var port: Port = _state_port(player_id)
	port.add_building(building, port.position + PLACE)
	port.stockpile = stock.duplicate()


func _submit(player_id: int, order: Order) -> String:
	return _simulation.submit(player_id, order)


func _port(player_id: int) -> Port:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict()).own_ports()[0]


func _state_port(player_id: int) -> Port:
	return _simulation._state.ports[_simulation.view_for(player_id).own_ports()[0].id]
