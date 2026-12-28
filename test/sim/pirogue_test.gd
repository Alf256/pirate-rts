extends GdUnitTestSuite
## Les navires des Indigènes : une grande pirogue pour amiral, et des pirogues à balancier. Ni
## canon, ni classe ; elles portent, et abordent avec peu de chances.

const ISLANDER_ID: int = 1
const FRENCH_ID: int = 2
const PORTS: Array[Vector2] = [Vector2(0, -300), Vector2(600, -300)]

var _balance: Balance
var _simulation: Simulation


func before_test() -> void:
	_balance = TestBalance.free_wood()
	_balance.ship_vision = 5000.0  # Le brouillard est testé à part.
	var goods: Array[int] = [Goods.WOOD, Goods.FOOD, Goods.STONE, Goods.FURS]
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.ISLANDER, Faction.FRENCH], [PORTS[0] + Vector2(0, 160), PORTS[1] + Vector2(0, 160)],
		5000, TestMaps.open_sea_with(goods, PORTS), PORTS
	), _balance)


func test_the_flagship_is_a_great_pirogue_without_guns() -> void:
	var flagship: Ship = _flagship(ISLANDER_ID)
	assert_str(ShipClass.name_of(flagship)).is_equal("Grande pirogue")
	assert_int(_balance.gun_limit_of(flagship)).is_equal(0)
	assert_dict(flagship.guns).is_empty()
	assert_int(flagship.powder).is_equal(0)
	assert_float(_balance.max_hull_of(flagship)).is_greater(_balance.max_hull_of(_outrigger()) * 2.0)


func test_a_village_builds_an_outrigger_for_wood_and_food() -> void:
	var port: Port = _state().ports_of(ISLANDER_ID)[0]
	port.stockpile = {Goods.WOOD: 2, Goods.FOOD: 1}
	assert_str(_simulation.submit(ISLANDER_ID, ConstructionSystem.build_order(port.id))).is_empty()
	assert_int(port.stock_of(Goods.WOOD)).is_equal(0)
	assert_float(port.build_duration).is_equal(45.0)
	_simulation.advance(80.0)
	var built: Array = _state().ships.values().filter(func(ship: Ship) -> bool:
		return ship.owner_id == ISLANDER_ID and not ship.is_flagship
	)
	assert_int(built.size()).is_equal(1)
	assert_str(ShipClass.name_of(built[0])).is_equal("Pirogue à balancier")


func test_an_outrigger_is_light_fast_and_carries_one_cargo() -> void:
	var ship: Ship = _outrigger()
	assert_float(_balance.max_hull_of(ship)).is_equal_approx(60.0, 0.01)
	assert_float(_balance.ship_speed * _balance.factor_of(ship, &"speed")).is_equal_approx(22.0, 0.01)
	assert_int(_balance.holds_of(ship)).is_equal(1)
	assert_int(_balance.gun_limit_of(ship)).is_equal(0)


func test_an_outrigger_sails_and_loads() -> void:
	var port: Port = _state().ports_of(ISLANDER_ID)[0]
	port.stockpile = {Goods.FURS: 1}
	var ship: Ship = _outrigger()
	var start: Vector2 = ship.position
	_simulation.submit(ISLANDER_ID, MovementSystem.move_order([ship.id], start + Vector2(0, 200)))
	_simulation.advance(5.0)
	assert_float(ship.position.distance_to(start)).is_greater(60.0)
	ship.cancel_orders()
	ship.position = port.position + Vector2(0, 12)
	assert_str(_simulation.submit(
		ISLANDER_ID, LoadingSystem.load_order([ship.id], port.id, Goods.FURS)
	)).is_empty()
	_simulation.advance(1.0)
	assert_array(ship.hold).is_equal([Goods.FURS])


func test_a_pirogue_never_takes_a_gun_nor_a_class() -> void:
	var port: Port = _state().ports_of(ISLANDER_ID)[0]
	var ship: Ship = _outrigger()
	ship.position = port.position + Vector2(0, 12)
	ship.gain_experience(_balance, 20)
	for goods: int in Goods.ALL:
		port.stockpile[goods] = 20
	for ship_class: int in ShipClass.CHOICES:
		assert_str(_simulation.submit(
			ISLANDER_ID, ShipClassSystem.choose_order(ship.id, ship_class)
		)).contains("pirogue")
	# Ses améliorations ne parlent pas de canons.
	assert_array(ShipUpgrade.choices(ship)).contains_exactly_in_any_order(
		[ShipUpgrade.HOLD, ShipUpgrade.WINDWARD]
	)
	assert_str(_simulation.submit(
		ISLANDER_ID, ShipUpgradeSystem.choose_order(ship.id, ShipUpgrade.RAPID_FIRE)
	)).contains("canon")
	assert_str(_simulation.submit(
		ISLANDER_ID, ShipUpgradeSystem.choose_order(ship.id, ShipUpgrade.HOLD)
	)).is_empty()
	assert_int(_balance.holds_of(ship)).is_equal(2)


func test_it_boards_a_weakened_ship_one_time_in_five() -> void:
	var target: Ship = _flagship(FRENCH_ID)
	assert_float(_balance.boarding_chance(_outrigger(), Faction.ISLANDER, target)).is_equal_approx(0.2, 0.001)
	assert_float(_balance.boarding_chance(_flagship(ISLANDER_ID), Faction.ISLANDER, target)).is_equal_approx(0.2, 0.001)
	target.level = 3
	assert_float(_balance.boarding_chance(_outrigger(), Faction.ISLANDER, target)).is_equal_approx(
		_balance.boarding_chance_min, 0.001
	)


func test_the_shown_chance_is_the_drawn_one() -> void:
	var won: int = 0
	var tries: int = 400
	for index: int in tries:
		var ship: Ship = _outrigger()
		var target: Ship = _state().add_ship(FRENCH_ID, Vector2(0, 900), 0.0, ShipClass.SMALL)
		var chance: float = _balance.boarding_chance(ship, Faction.ISLANDER, target)
		assert_float(chance).is_equal_approx(0.2, 0.001)
		(_system() as BoardingSystem)._try_capture(_state(), ship, target)
		won += int(target.owner_id == ISLANDER_ID or target.hull <= 0.0)
		_state().ships.erase(ship.id)
		_state().ships.erase(target.id)
	assert_float(float(won) / tries).is_between(0.13, 0.27)


func test_a_prize_joins_the_fleet() -> void:
	TestBalance.sure_boarding(_balance)
	var ship: Ship = _outrigger()
	var target: Ship = _state().add_ship(FRENCH_ID, ship.position + Vector2(5, 0), 0.0, ShipClass.SMALL)
	target.guns = {}
	target.hull = 10.0
	assert_str(_simulation.submit(
		ISLANDER_ID, BoardingSystem.board_order([ship.id], target.id)
	)).is_empty()
	_simulation.advance(_balance.boarding_time_of(ship) + 1.0)
	assert_int(target.owner_id).is_equal(ISLANDER_ID)
	assert_int(target.type).is_equal(ShipType.FRIGATE)


func test_a_pirogue_carries_one_unit() -> void:
	var ship: Ship = _outrigger()
	assert_bool(ship.is_fishing_boat()).is_false()
	var units: Array[Soldiers] = []
	for index: int in 2:
		var unit := Soldiers.new()
		unit.id = _state().new_id()
		unit.owner_id = ISLANDER_ID
		unit.faction = Faction.ISLANDER
		unit.count = _balance.soldiers_per_unit
		_state().soldiers[unit.id] = unit
		units.append(unit)
	units[0].ship_id = ship.id
	assert_array(_state().soldiers_aboard(ship.id)).has_size(1)
	assert_str(_simulation.submit(
		ISLANDER_ID, SoldiersSystem.embark_order(units[1].id, ship.id)
	)).contains("déjà des soldats")


func test_the_sunk_flagship_becomes_a_raft() -> void:
	var flagship: Ship = _flagship(ISLANDER_ID)
	flagship.hull = 0.0
	_simulation.advance(0.1)
	assert_bool(flagship.is_raft).is_true()


func test_the_fishing_village_arms_a_fishing_pirogue() -> void:
	var boat: Ship = _state().add_ship(ISLANDER_ID, Vector2(0, 500), 0.0, ShipClass.FISHING_BOAT)
	assert_str(ShipClass.name_of(boat)).is_equal("Pirogue de pêche")
	assert_bool(boat.is_pirogue()).is_false()
	assert_float(_balance.max_hull_of(boat)).is_equal_approx(30.0, 0.01)


func _outrigger() -> Ship:
	return _state().add_ship(ISLANDER_ID, Vector2(0, 600), 0.0, ShipClass.SMALL)


func _flagship(player_id: int) -> Ship:
	for ship: Ship in _state().ships.values():
		if ship.owner_id == player_id and ship.is_flagship:
			return ship
	return null


func _system() -> GameSystem:
	return BoardingSystem.new()


func _state() -> Match:
	return _simulation._state
