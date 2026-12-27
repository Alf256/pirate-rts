extends GdUnitTestSuite
## Scierie : posée près des arbres, elle les abat seule et sa charrette rapporte le bois.
## Le prix de la première est gardé pour elle.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const FRENCH_PORT: Vector2 = Vector2.ZERO
const PIRATE_PORT: Vector2 = Vector2(600, 0)
const PLACE: Vector2 = Vector2(0, 30)
const GROVE: Vector2 = Vector2(0, 42)
const FIELD: Vector2 = Vector2(45, 0)

var _balance: Balance
var _simulation: Simulation
var _state: Match


func before_test() -> void:
	_balance = TestBalance.endless_day()
	_start(12)


func test_the_port_builds_it_then_it_works_alone() -> void:
	assert_str(_build(PLACE)).is_empty()
	assert_int(_port().stock_of(Goods.WOOD)).is_equal(
		_balance.starting_wood - _balance.sawmill_cost[Goods.WOOD]
	)
	TestMaps.finish_works(_simulation)
	assert_array(_port().buildings).contains_exactly([Building.SAWMILL])
	var cart: FarmCart = _cart()
	assert_int(cart.goods).is_equal(Goods.WOOD)
	assert_bool(cart.is_loading).is_true()
	_simulation.advance(_balance.sawmill_time)
	assert_int(_port().stock_of(Goods.WOOD)).is_equal(1)
	_simulation.advance(_balance.sawmill_time)
	assert_int(_port().stock_of(Goods.WOOD)).is_equal(2)


func test_it_fells_the_nearest_trees_one_by_one() -> void:
	_add_sawmill()
	_simulation.advance(1.0)
	var trees: PackedInt32Array = _cart().trees.duplicate()
	assert_int(trees.size()).is_equal(_balance.trees_per_load)
	var farthest: float = 0.0
	for tree: int in trees:
		farthest = maxf(farthest, _distance(tree))
	for tree: int in _state.map.forest().near(PLACE, _balance.sawmill_reach):
		if tree not in trees:
			assert_float(_distance(tree)).is_greater_equal(farthest - 0.001)
	assert_int(_state.felled.size()).is_equal(0)
	_simulation.advance(_cart().loading_time / 2.0)
	assert_int(_state.felled.size()).is_equal(_balance.trees_per_load / 2)
	assert_bool(_state.felled.has(trees[0])).is_true()
	_simulation.advance(_cart().loading_time / 2.0)
	for tree: int in trees:
		assert_bool(_state.felled.has(tree)).is_true()
	assert_int(_cart().carried).is_equal(Goods.WOOD)


func test_it_says_once_that_the_trees_are_missing_then_waits_for_them() -> void:
	_start(6)
	_add_sawmill()
	_simulation.advance(_balance.sawmill_time * 2.0)
	# Il reste deux arbres : pas de quoi remplir une charrette.
	assert_int(_port().stock_of(Goods.WOOD)).is_equal(1)
	assert_int(_state.felled.size()).is_equal(_balance.trees_per_load)
	assert_bool(_view(FRENCH_ID).farm_carts[_cart().id].is_short).is_true()
	assert_int(_warnings(FRENCH_ID)).is_equal(1)
	assert_int(_warnings(PIRATE_ID)).is_equal(0)
	_simulation.advance(_balance.tree_regrowth_time + _balance.sawmill_time)
	assert_int(_port().stock_of(Goods.WOOD)).is_greater(1)
	assert_int(_warnings(FRENCH_ID)).is_equal(0)


func test_a_port_has_two_at_most_each_with_its_own_trees() -> void:
	_port().stockpile[Goods.WOOD] = 9
	assert_str(_build(PLACE)).is_empty()
	TestMaps.finish_works(_simulation)
	assert_str(_build(PLACE + Vector2(12, 0))).is_empty()
	TestMaps.finish_works(_simulation)
	_simulation.advance(1.0)
	assert_int(_port().buildings.count(Building.SAWMILL)).is_equal(2)
	assert_str(_build(PLACE - Vector2(12, 0))).contains("ses 2 scieries")
	var one: FarmCart = _state.farm_cart_at(_port().building_places[0])
	var other: FarmCart = _state.farm_cart_at(_port().building_places[1])
	assert_int(one.trees.size() + other.trees.size()).is_greater(0)
	for tree: int in one.trees:
		assert_bool(tree in other.trees).is_false()


func test_a_place_without_enough_trees_around_is_refused() -> void:
	assert_str(_build(Vector2(0, -30))).is_equal(Sawmill.NO_TREES)
	assert_str(_build(Vector2(0, 90))).contains("trop loin")


func test_the_wood_of_the_first_sawmill_cannot_be_spent() -> void:
	var opening: Order = OpeningSystem.open_order(_port().id, Goods.FOOD)
	assert_str(_simulation.submit(FRENCH_ID, opening)).is_equal(
		"Gardez 2 bois pour votre première scierie : bâtissez-la d'abord"
	)
	# Ce qui reste au-dessus se dépense.
	_port().stockpile[Goods.WOOD] = 4
	assert_str(_simulation.submit(FRENCH_ID, opening)).is_empty()
	assert_int(_port().stock_of(Goods.WOOD)).is_equal(2)
	_port().stockpile[Goods.STONE] = 5
	var ship: Order = ConstructionSystem.build_order(_port().id)
	_port().stockpile[Goods.FOOD] = 5
	assert_str(_simulation.submit(FRENCH_ID, ship)).contains("première scierie")
	# Le chantier lancé, plus rien n'est gardé ; la scierie perdue, le bois l'est de nouveau.
	_port().stockpile[Goods.WOOD] = 2
	_port().is_keeping_wood = false
	assert_str(_simulation.submit(FRENCH_ID, ship)).is_empty()
	_simulation.advance(Simulation.STEP)
	assert_bool(_port().is_keeping_wood).is_true()


func test_its_site_frees_the_wood_and_only_its_owner_knows() -> void:
	_port().stockpile[Goods.WOOD] = 4
	assert_str(_build(PLACE)).is_empty()
	assert_int(Sawmill.kept_wood(_balance, _view(FRENCH_ID).own_ports()[0])).is_equal(0)
	assert_bool(_view(PIRATE_ID).own_ports()[0].is_keeping_wood).is_true()
	assert_bool(_view(FRENCH_ID).ports[_view(PIRATE_ID).own_ports()[0].id].is_keeping_wood).is_false()


func test_a_powder_mill_leaves_the_kept_wood() -> void:
	_port().add_building(Building.POWDER_MILL, Vector2(-20, 0))
	_port().stockpile = {Goods.WOOD: 2, Goods.STONE: 3}
	_simulation.advance(20.0)
	assert_int(_port().stock_of(Goods.WOOD)).is_equal(2)
	_port().stockpile[Goods.WOOD] = 3
	_simulation.advance(1.0)
	assert_int(_port().stock_of(Goods.WOOD)).is_equal(2)


func test_a_lost_sawmill_stops_and_a_captured_one_serves_the_new_owner() -> void:
	_add_sawmill()
	_simulation.advance(1.0)
	var cart: FarmCart = _cart()
	_state.transfer_port(_port(), PIRATE_ID)
	_simulation.advance(1.0)
	assert_bool(_state.farm_carts.has(cart.id)).is_false()
	assert_int(_cart().owner_id).is_equal(PIRATE_ID)
	_state.ports[cart.port_id].remove_building(0)
	_simulation.advance(1.0)
	assert_object(_cart()).is_null()


## `trees` : arbres plantés autour de `GROVE`.
func test_others_learn_which_trees_are_cut_only_when_they_see_them() -> void:
	_add_sawmill()
	_simulation.advance(1.0)
	var trees: PackedInt32Array = _cart().trees.duplicate()
	assert_array(_view(FRENCH_ID).fellings[PLACE]).is_equal(trees)
	assert_dict(_view(PIRATE_ID).fellings).is_empty()
	# Un seul des arbres est en vue.
	var spot: Vector2 = _state.map.forest().position_of(trees[0])
	_balance.soldiers_vision = 0.5
	_state.add_soldiers(PIRATE_ID, spot)
	assert_array(_view(PIRATE_ID).fellings[PLACE]).is_equal(PackedInt32Array([trees[0]]))
	_simulation.advance(_cart().loading_time)
	assert_dict(_view(PIRATE_ID).fellings).is_empty()
	for tree: int in _view(FRENCH_ID).fellings[PLACE]:
		assert_bool(tree in trees).is_false()


func _start(trees: int) -> void:
	var map := SeaMap.open_sea()
	map.deposits.append(Deposit.create(Goods.FOOD, FIELD))
	for index: int in trees:
		map.planted.append(GROVE + Vector2(2.5 * (index % 4) - 4.0, 2.5 * (index / 4)))
	TestMaps.plant(map, PIRATE_PORT + Vector2(0, 40))
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(0, -160), Vector2(600, -160)],
		_balance.target_score, map, [FRENCH_PORT, PIRATE_PORT]
	), _balance)
	_state = _simulation._state


func _build(place: Vector2) -> String:
	return _simulation.submit(
		FRENCH_ID, BuildingSystem.build_order(_port().id, Building.SAWMILL, place)
	)


func _add_sawmill() -> void:
	_port().add_building(Building.SAWMILL, PLACE)
	_port().stockpile.clear()


func _warnings(player_id: int) -> int:
	return _simulation.take_events(player_id).filter(func(event: MatchEvent) -> bool:
		return event.type == ExploitationSystem.OUT_OF_TREES
	).size()


func _cart() -> FarmCart:
	return _state.farm_cart_at(PLACE)


func _distance(tree: int) -> float:
	return _state.map.forest().position_of(tree).distance_to(PLACE)


func _port() -> Port:
	return _state.ports.values()[0]


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())
