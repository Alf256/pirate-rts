extends GdUnitTestSuite
## L'indigoterie, extension de la carrière des Français, et l'indigo que les autres convoitent.

const OWNER_ID: int = 1
const ENEMY_ID: int = 2
const QUARRY: Vector2 = Vector2(45, 0)
const PLENTY: int = 999

var _balance: Balance
var _simulation: Simulation
var _state: Match


func before_test() -> void:
	_start(Faction.FRENCH, Faction.PIRATE)


func test_a_french_quarry_gets_one_up_to_level_five_by_paying() -> void:
	for goods: int in [Goods.STONE, Goods.RUM]:
		_port().stockpile[goods] = PLENTY
	for level: int in Balance.MAX_LEVEL:
		assert_int(_port().indigo_level).is_equal(level)
		var wood: int = _port().stock_of(Goods.WOOD)
		assert_str(_extend(Goods.STONE)).is_empty()
		assert_int(wood - _port().stock_of(Goods.WOOD)).is_equal(
			_balance.extension_cost(level)[Goods.WOOD]
		)
		TestMaps.finish_works(_simulation)
	assert_int(_port().indigo_level).is_equal(5)
	assert_str(_extend(Goods.STONE)).contains("maximum")
	assert_int(_port().opened_level(Goods.STONE)).is_equal(1)


func test_only_a_quarry_gets_one() -> void:
	_port().opened.append(Goods.FOOD)
	_port().harvestable.append(Goods.FOOD)
	assert_str(_extend(Goods.FOOD)).contains("carrière")


func test_nobody_else_knows_how_to_make_it() -> void:
	for faction: int in [Faction.SPANISH, Faction.PIRATE]:
		_start(faction, Faction.FRENCH)
		assert_str(_extend(Goods.STONE)).contains("Français")
		assert_bool(Goods.can_obtain(faction, Goods.INDIGO)).is_false()
	assert_bool(Goods.can_obtain(Faction.FRENCH, Goods.INDIGO)).is_true()


func test_its_own_cart_brings_indigo_faster_at_each_level() -> void:
	assert_object(_state.farm_cart_for(_port(), Goods.INDIGO)).is_null()
	var shortest: float = INF
	for level: int in range(1, Balance.MAX_LEVEL + 1):
		_start(Faction.FRENCH, Faction.PIRATE)
		_port().indigo_level = level
		_simulation.advance(Simulation.STEP)
		var cart: FarmCart = _state.farm_cart_for(_port(), Goods.INDIGO)
		var trip: float = 2.0 * RoadSystem.length_of(cart.road) / _balance.cart_speed
		var whole: float = _balance.indigo_time / (1.0 + _balance.exploitation_speed[level - 1])
		assert_float(cart.loading_time + trip).is_equal_approx(whole, 0.01)
		assert_float(whole).is_less(shortest)
		shortest = whole
		_simulation.advance(whole + 1.0)
		assert_int(_port().stock_of(Goods.INDIGO)).is_equal(1)
		# La carrière travaille de son côté.
		assert_int(_port().stock_of(Goods.STONE)).is_greater(0)


func test_it_stops_at_night() -> void:
	_port().indigo_level = 1
	_simulation.advance(1.0)
	var cart: FarmCart = _state.farm_cart_for(_port(), Goods.INDIGO)
	_balance.day_duration = _state.time
	_simulation.advance(1.0)
	var left: float = cart.time_left
	_simulation.advance(20.0)
	assert_float(cart.time_left).is_equal(left)


func test_a_captured_colony_keeps_making_it() -> void:
	_port().indigo_level = 2
	_simulation.advance(1.0)
	_port().owner_id = ENEMY_ID
	_simulation.advance(1.0)
	assert_int(_state.farm_cart_for(_port(), Goods.INDIGO).owner_id).is_equal(ENEMY_ID)
	assert_str(_extend(Goods.STONE, ENEMY_ID)).contains("Français")


func test_a_load_is_worth_fifty_points_in_europe() -> void:
	assert_bool(Goods.is_exportable(Goods.INDIGO)).is_true()
	assert_int(UniqueBuilding.export_points(_state, OWNER_ID, Goods.INDIGO)).is_equal(50)


func test_a_stolen_load_is_worth_a_hundred() -> void:
	var points: Array[int] = []
	for hold: Array in [[], [Goods.GOLD], [Goods.INDIGO]]:
		_start(Faction.FRENCH, Faction.PIRATE)
		var prey: Ship = _ship_of(OWNER_ID)
		prey.hold.assign(hold)
		var before: int = _state.players[ENEMY_ID].score
		BoardingSystem.new()._capture(_state, _ship_of(ENEMY_ID), prey)
		points.append(_state.players[ENEMY_ID].score - before)
	assert_int(points[1] - points[0]).is_equal(50)
	assert_int(points[2] - points[0]).is_equal(100)


func test_everyone_sees_its_level() -> void:
	_port().indigo_level = 3
	assert_int(Port.from_dict(_port().to_dict(false)).indigo_level).is_equal(3)


func _start(owner: int, enemy: int) -> void:
	_balance = TestBalance.endless_day()
	var map := SeaMap.open_sea()
	map.deposits.append(Deposit.create(Goods.STONE, QUARRY))
	_simulation = Simulation.new(MatchConfig.create(
		[owner, enemy], [Vector2(0, 300), Vector2(1000, 300)],
		_balance.target_score, map, [Vector2.ZERO, Vector2(1000, 0)]
	), _balance)
	_state = _simulation._state
	_state.players[OWNER_ID].skills.assign([&"indigo_works"])
	_port().opened = [Goods.STONE]
	for goods: int in [Goods.WOOD, Goods.FOOD, Goods.CLOTH]:
		_port().stockpile[goods] = PLENTY
	_simulation.advance(Simulation.STEP)


func _extend(goods: int, player_id: int = OWNER_ID) -> String:
	return _simulation.submit(
		player_id,
		FarmExtensionSystem.farm_order(FarmExtensionSystem.EXTEND_INDIGO, _port().id, goods)
	)


func _ship_of(player_id: int) -> Ship:
	for ship: Ship in _state.ships.values():
		if ship.owner_id == player_id:
			return ship
	return null


func _port() -> Port:
	return _state.ports.values()[0]
