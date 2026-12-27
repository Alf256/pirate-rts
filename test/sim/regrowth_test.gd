extends GdUnitTestSuite
## Un arbre abattu repousse au même endroit, sauf près de ce qui est bâti ou sous une unité.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const FRENCH_PORT: Vector2 = Vector2.ZERO
const GROVE: Vector2 = Vector2(0, 40)
## Trop près du port pour y repousser.
const CLOSE: Vector2 = Vector2(0, -10)

var _balance: Balance
var _map: SeaMap
var _simulation: Simulation


func before_test() -> void:
	_balance = Balance.new()
	_map = SeaMap.open_sea()
	TestMaps.plant(_map, GROVE, 1)
	TestMaps.plant(_map, CLOSE, 1)
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(0, 5), Vector2(1000, 5)],
		_balance.target_score, _map, [FRENCH_PORT, Vector2(1000, 0)]
	), _balance)


func test_a_tree_grows_back_at_the_same_place_at_the_same_time_for_everyone() -> void:
	_fell(GROVE)
	_simulation.take_events(FRENCH_ID)
	_simulation.take_events(PIRATE_ID)
	var stage_time: float = _balance.tree_regrowth_time / 3.0
	for stage: int in [RegrowthSystem.SAPLING, RegrowthSystem.YOUNG, RegrowthSystem.TREE]:
		_simulation.advance(stage_time - 5.0)
		assert_int(_grown(FRENCH_ID).size()).is_equal(0)
		_simulation.advance(5.0 + (1.0 if stage == RegrowthSystem.SAPLING else 0.0))
		var expected: Array = [[_tree_at(GROVE), stage]]
		assert_array(_grown(FRENCH_ID)).is_equal(expected)
		assert_bool(_is_felled(GROVE)).is_equal(stage != RegrowthSystem.TREE)
	assert_dict(_state().growth).is_empty()
	assert_dict(_state().regrowth).is_empty()


func test_the_land_cleared_around_what_is_built_stays_clear() -> void:
	var place: Vector2 = GROVE + Vector2(11, 0)
	_fell(CLOSE)
	_fell(GROVE)
	_simulation.advance(_balance.tree_regrowth_time * 0.5)
	assert_int(_state().growth[_tree_at(GROVE)]).is_equal(RegrowthSystem.SAPLING)
	_simulation.take_events(FRENCH_ID)
	_port().add_building(Building.TOWER, place)
	_simulation.advance(_balance.tree_regrowth_time * 3.0)
	# La pousse déjà là disparaît.
	assert_array(_grown(FRENCH_ID)).is_equal([[_tree_at(GROVE), RegrowthSystem.BARE]])
	assert_bool(_is_felled(GROVE)).is_true()
	assert_bool(_is_felled(CLOSE)).is_true()
	# Le bâtiment détruit, la forêt reprend sa place.
	_port().remove_building(0)
	_simulation.advance(_balance.tree_regrowth_time * 1.5)
	assert_bool(_is_felled(GROVE)).is_false()
	assert_bool(_is_felled(CLOSE)).is_true()


func test_a_building_site_and_an_exploitation_keep_the_ground_clear() -> void:
	_fell(GROVE)
	var site: Worksite = Worksite.create(Worksite.Kind.BUILDING, GROVE + Vector2(5, 0), INF)
	site.building = Building.TOWER
	WorksiteSystem.start(_state(), _port(), site, {})
	_simulation.advance(_balance.tree_regrowth_time * 1.5)
	assert_dict(_state().growth).is_empty()
	_state().worksites.clear()
	_map.deposits.append(Deposit.create(Goods.STONE, GROVE + Vector2(-9, 0)))
	_port().opened.append(Goods.STONE)
	_simulation.advance(_balance.tree_regrowth_time * 1.5)
	assert_dict(_state().growth).is_empty()


func test_a_nursery_makes_the_trees_of_its_sawmill_grow_back_faster() -> void:
	assert_array(_balance.nursery_speed).is_equal([0.2, 0.4, 0.6, 0.8, 1.0])
	# Trop loin de la seconde scierie : la sienne ne compte pas.
	_port().add_building(Building.SAWMILL, GROVE + Vector2(15, 0))
	_port().add_building(Building.SAWMILL, GROVE + Vector2(-25, 0))
	_port().building_nurseries[1] = 5
	for level: int in [0, 1, 3, 5]:
		_port().building_nurseries[0] = level
		_fell(GROVE)
		var time: float = _balance.tree_regrowth_time / (1.0 + 0.2 * level)
		_simulation.advance(time - 5.0)
		assert_bool(_is_felled(GROVE)).is_true()
		_simulation.advance(9.0)
		assert_bool(_is_felled(GROVE)).is_false()


func test_a_tree_waits_for_a_unit_to_leave() -> void:
	_fell(GROVE)
	var soldiers: Soldiers = _state().add_soldiers(FRENCH_ID, GROVE)
	_simulation.advance(_balance.tree_regrowth_time * 1.2)
	assert_dict(_state().growth).is_empty()
	soldiers.position += Vector2(10, 0)
	_simulation.advance(_balance.regrowth_retry_time + 1.0)
	assert_int(_state().growth[_tree_at(GROVE)]).is_equal(RegrowthSystem.SAPLING)


func test_a_player_who_comes_back_sees_the_forest_as_it_is() -> void:
	_fell(GROVE)
	_simulation.advance(_balance.tree_regrowth_time * 0.4)
	_simulation.set_absent(PIRATE_ID, true)
	_simulation.take_events(PIRATE_ID)
	_simulation.set_absent(PIRATE_ID, false)
	assert_array(_grown(PIRATE_ID)).is_equal([[_tree_at(GROVE), RegrowthSystem.SAPLING]])


func test_a_forest_felled_at_once_grows_back_without_a_slow_step() -> void:
	var map: SeaMap = CaribbeanMap.create()
	var state := Match.new(_balance, 1000, map)
	state.add_player(FRENCH_ID, Faction.FRENCH)
	state.add_port(FRENCH_ID, map.start_ports[0])
	var trees: PackedInt32Array = range(mini(map.forest().size(), 5000))
	Woodcutting.fell(state, trees)
	var system := RegrowthSystem.new()
	var longest: int = 0
	var stages: float = _balance.tree_regrowth_time + 3.0 * trees.size() / _balance.tree_regrowth_batch
	for second: int in ceili(stages) + 10:
		state.time += 1.0
		var start: int = Time.get_ticks_usec()
		system.tick(state, 1.0)
		longest = maxi(longest, Time.get_ticks_usec() - start)
	assert_int(state.felled.size()).is_less(200)
	assert_dict(state.growth).is_empty()
	# Un pas dure 50 ms : large, pour une machine chargée.
	assert_int(longest).is_less(25000)


func test_a_trial_goes_three_times_faster_and_keeps_its_first_clearing() -> void:
	var trial: Balance = Balance.trial()
	assert_float(trial.tree_regrowth_time).is_equal(_balance.tree_regrowth_time / Balance.TRIAL_SPEED)
	assert_float(trial.herd_return_time).is_equal(_balance.herd_return_time / Balance.TRIAL_SPEED)
	var simulation := Simulation.new(MatchConfig.create(
		[Faction.FRENCH], [Vector2(0, 5)], trial.target_score, _map, [FRENCH_PORT]
	), trial)
	assert_int(simulation._state.felled.size()).is_equal(1)
	assert_dict(simulation._state.regrowth).is_empty()


func _state() -> Match:
	return _simulation._state


func _port() -> Port:
	return _state().ports.values()[0]


func _fell(place: Vector2) -> void:
	Woodcutting.fell(_state(), [_tree_at(place)])


func _tree_at(place: Vector2) -> int:
	return _map.forest().near(place, 0.1)[0]


func _is_felled(place: Vector2) -> bool:
	return _state().felled.has(_tree_at(place))


## Arbre et stade de chaque annonce reçue.
func _grown(player_id: int) -> Array:
	var grown: Array = []
	for event: MatchEvent in _simulation.take_events(player_id):
		if event.type == RegrowthSystem.GROWN:
			for tree: int in event.data[Woodcutting.TREES] as PackedInt32Array:
				grown.append([tree, event.data[RegrowthSystem.STAGE]])
	return grown
