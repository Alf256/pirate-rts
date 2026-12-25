extends GdUnitTestSuite
## Les colons abattent les arbres que le joueur désigne, et ils disparaissent.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const FRENCH_PORT: Vector2 = Vector2.ZERO
const PIRATE_PORT: Vector2 = Vector2(1000, 0)
## Deux bosquets de six arbres près du port français, et un hors de portée.
const NORTH: Vector2 = Vector2(0, -20)
const SOUTH: Vector2 = Vector2(0, 20)
const FAR: Vector2 = Vector2(0, 130)
const GROVE_SIZE: int = 6

var _balance: Balance
var _map: SeaMap
var _simulation: Simulation


func before_test() -> void:
	_balance = Balance.new()
	_balance.starting_wood = 0
	_balance.starting_stockpile = 0
	# Ici, rien ne repousse : voir `regrowth_test`.
	_balance.tree_regrowth_time = 100000.0
	_map = SeaMap.open_sea()
	_map.deposits.append(Deposit.create(Goods.GOLD, FRENCH_PORT + Vector2(20, 0)))
	for grove: Vector2 in [NORTH, SOUTH, FAR]:
		TestMaps.plant(_map, grove, GROVE_SIZE)
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(0, 5), Vector2(1000, 5)],
		_balance.target_score, _map, [FRENCH_PORT, PIRATE_PORT]
	), _balance)


func test_settlers_cut_the_chosen_trees_one_by_one_then_bring_the_wood() -> void:
	assert_str(_cut(SOUTH)).is_empty()
	_simulation.advance(_walk_time() + 1.0)
	assert_bool(_unit().is_working).is_true()
	assert_vector(_unit().work_place).is_equal(SOUTH)
	assert_int(_felled(FRENCH_ID).size()).is_equal(0)
	_simulation.advance(_balance.felling_time)
	assert_array(_felled(FRENCH_ID)).contains_exactly([_tree_at(SOUTH)])
	_simulation.advance(_balance.felling_time * (_balance.trees_per_load - 1))
	assert_int(_unit().carried).is_equal(Goods.WOOD)
	assert_int(_port().stock_of(Goods.WOOD)).is_equal(0)
	_simulation.advance(_walk_time())
	assert_int(_port().stock_of(Goods.WOOD)).is_equal(1)
	assert_int(_unit().experience).is_equal(1)
	assert_int(_simulation._state.felled.size()).is_equal(_balance.trees_per_load)


## Elles s'éloignent peu à peu de l'arbre désigné, jusqu'à raser les deux bosquets.
func test_they_go_on_with_the_nearest_trees_until_none_is_left() -> void:
	_cut(NORTH)
	_simulation.advance(_walk_time() * 4.0 + _balance.felling_time * GROVE_SIZE + 5.0)
	for index: int in GROVE_SIZE:
		assert_bool(_is_felled(NORTH + Vector2(index * 0.5, 0))).is_true()
	_simulation.advance(1000.0)
	assert_int(_simulation._state.felled.size()).is_equal(GROVE_SIZE * 2)
	assert_bool(_is_felled(FAR)).is_false()
	assert_bool(_unit().is_travelling()).is_false()
	assert_vector(_unit().position).is_equal(FRENCH_PORT)


func test_two_units_never_cut_the_same_tree() -> void:
	var second: Settlers = _simulation._state.add_settlers(_state_port())
	_cut(SOUTH)
	_simulation.submit(FRENCH_ID, WoodcuttingSystem.cut_order(second.id, SOUTH))
	_simulation.advance(1.0)
	var first: PackedInt32Array = _unit().trees
	assert_int(first.size()).is_equal(_balance.trees_per_load)
	assert_int(second.trees.size()).is_equal(_balance.trees_per_load)
	for tree: int in second.trees:
		assert_bool(tree in first).is_false()


## Dégager le terrain reste possible : le bois en trop est perdu.
func test_a_full_stock_does_not_stop_the_trees_the_player_points_at() -> void:
	_state_port().stockpile[Goods.WOOD] = _state_port().stockpile_limit(_balance)
	_cut(SOUTH)
	_simulation.advance(_walk_time() * 2.0 + _balance.felling_time * _balance.trees_per_load + 1.0)
	assert_int(_simulation._state.felled.size()).is_greater_equal(_balance.trees_per_load)
	assert_int(_port().stock_of(Goods.WOOD)).is_equal(_state_port().stockpile_limit(_balance))
	# Ensuite, ils attendent une place comme pour toute autre ressource.
	assert_bool(_unit().is_travelling()).is_false()


func test_impossible_orders_say_why() -> void:
	assert_str(_cut(Vector2(30, 30))).contains("pas d'arbre")
	assert_str(_cut(FAR)).contains("trop loin")
	assert_str(_simulation.submit(
		PIRATE_ID, WoodcuttingSystem.cut_order(_unit().id, SOUTH)
	)).contains("pas à vous")
	_cut(SOUTH)
	_simulation.advance(_walk_time() + _balance.felling_time + 1.0)
	assert_str(_cut(SOUTH - Vector2(0.6, 0))).contains("pas d'arbre")


func test_everyone_sees_the_trees_fall_even_after_coming_back() -> void:
	_simulation.set_absent(PIRATE_ID, true)
	_cut(SOUTH)
	_simulation.advance(_walk_time() + _balance.felling_time + 1.0)
	_simulation.take_events(PIRATE_ID)
	_simulation.set_absent(PIRATE_ID, false)
	assert_array(_felled(PIRATE_ID)).contains([_tree_at(SOUTH)])


func test_experienced_settlers_cut_faster() -> void:
	assert_float(_balance.felling_time_at(3)).is_less(_balance.felling_time_at(1))


func _cut(place: Vector2) -> String:
	# Comme par le réseau.
	var data: Dictionary = WoodcuttingSystem.cut_order(_unit().id, place).to_dict()
	return _simulation.submit(FRENCH_ID, Order.from_dict(data))


func _walk_time() -> float:
	return (SOUTH.length() - WoodcuttingSystem.ARM_LENGTH) / _balance.settlers_speed


func _tree_at(place: Vector2) -> int:
	return _map.forest().near(place, 0.1)[0]


func _is_felled(place: Vector2) -> bool:
	return _simulation._state.felled.has(_tree_at(place))


## Arbres dont la chute vient d'être annoncée à ce joueur.
func _felled(player_id: int) -> Array:
	var trees: Array = []
	for event: MatchEvent in _simulation.take_events(player_id):
		if event.type == WoodcuttingSystem.FELLED:
			trees.append_array(Array(event.data[WoodcuttingSystem.TREES] as PackedInt32Array))
	return trees


func _state_port() -> Port:
	return _simulation._state.ports.values()[0]


func _port() -> Port:
	return PlayerView.from_dict(_simulation.view_for(FRENCH_ID).to_dict()).own_ports()[0]


func _unit() -> Settlers:
	var view: PlayerView = PlayerView.from_dict(_simulation.view_for(FRENCH_ID).to_dict())
	return view.settlers_of(view.own_ports()[0].id)[0]
