extends GdUnitTestSuite
## Les petits navires et les quatre classes. Le joueur 1 est français, le 2 pirate, le 3
## espagnol.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const SPANISH_ID: int = 3

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _port: Port


func before_test() -> void:
	_balance = TestBalance.sure_boarding(TestBalance.free_wood())
	_balance.ship_vision = 5000.0  # Le brouillard est testé à part.
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE, Faction.SPANISH],
		[Vector2(60, 40), Vector2(0, 1400), Vector2(0, -1400)], 1000, SeaMap.open_sea(),
		[Vector2.ZERO, Vector2(0, 1500), Vector2(0, -1500)]
	), _balance)
	_state = _simulation._state
	_port = _state.ports_of(FRENCH_ID)[0]


func test_a_port_only_builds_the_small_ship_of_its_side() -> void:
	var names: Array[String] = []
	for player_id: int in [FRENCH_ID, PIRATE_ID, SPANISH_ID]:
		_state.players[player_id].max_ships = 2
		var port: Port = _state.ports_of(player_id)[0]
		port.stockpile = {Goods.WOOD: 2, Goods.FOOD: 1}
		assert_str(_simulation.submit(
			player_id, ConstructionSystem.build_order(port.id)
		)).is_empty()
	_simulation.advance(_balance.ship_build_time + 0.5)
	for player_id: int in [FRENCH_ID, PIRATE_ID, SPANISH_ID]:
		var ship: Ship = _view(player_id).own_ships().filter(
			func(each: Ship) -> bool: return not each.is_flagship
		)[0]
		assert_int(ship.ship_class).is_equal(ShipClass.SMALL)
		assert_float(ship.hull).is_equal(90.0)
		assert_int(_balance.holds_of(ship)).is_equal(1)
		names.append(ShipClass.name_of(ship))
	assert_array(names).is_equal(["Goélette", "Chébec", "Patache"])


func test_an_experienced_small_ship_chooses_its_class_for_good() -> void:
	var ship: Ship = _small(FRENCH_ID, Vector2(30, 0))
	ship.modules = [ShipModule.REINFORCED_SAILS]
	ship.ship_name = "La Tenace"
	ship.hull -= 20.0
	ship.experience = 1
	var order: Order = ShipClassSystem.choose_order(ship.id, ShipClass.GALLEON)
	assert_str(_simulation.submit(FRENCH_ID, order)).contains("2 points d'expérience")
	ship.experience = 3
	ship.position = Vector2(300, 0)
	assert_str(_simulation.submit(FRENCH_ID, order)).contains("près d'un de vos ports")
	ship.position = Vector2(30, 0)
	_port.stockpile = {Goods.WOOD: 3, Goods.STONE: 2}
	assert_str(_simulation.submit(FRENCH_ID, order)).is_equal("Il manque 1 toile")
	_port.stockpile[Goods.CLOTH] = 1
	assert_str(_simulation.submit(FRENCH_ID, order)).is_empty()
	var seen: Ship = _view(PIRATE_ID).ships[ship.id]
	assert_int(seen.ship_class).is_equal(ShipClass.GALLEON)
	assert_str(seen.ship_name).is_equal("La Tenace")
	assert_array(seen.modules).is_equal([ShipModule.REINFORCED_SAILS])
	assert_float(seen.hull).is_equal_approx(_balance.max_hull_of(ship) - 20.0, 0.01)
	assert_int(_view(FRENCH_ID).ships[ship.id].experience).is_equal(3)
	assert_int(_balance.holds_of(ship)).is_equal(2)
	assert_int(_port.stock_of(Goods.CLOTH)).is_equal(0)
	assert_str(_simulation.submit(
		FRENCH_ID, ShipClassSystem.choose_order(ship.id, ShipClass.FRIGATE)
	)).contains("déjà sa classe")


func test_every_side_can_take_every_class_and_keeps_its_ability() -> void:
	for player_id: int in [FRENCH_ID, PIRATE_ID, SPANISH_ID]:
		var port: Port = _state.ports_of(player_id)[0]
		for ship_class: int in ShipClass.CHOICES:
			var ship: Ship = _small(player_id, port.position + Vector2(30, 0))
			ship.experience = 3
			port.stockpile = {Goods.WOOD: 3, Goods.STONE: 2, Goods.CLOTH: 1}
			assert_str(_simulation.submit(
				player_id, ShipClassSystem.choose_order(ship.id, ship_class)
			)).is_empty()
			assert_int(ship.type).is_equal(ShipType.of_faction(_state.players[player_id].faction))
			_state.ships.erase(ship.id)


func test_the_flagship_keeps_its_type() -> void:
	var flagship: Ship = _view(FRENCH_ID).own_ships()[0]
	_state.ships[flagship.id].experience = 9
	assert_str(_simulation.submit(
		FRENCH_ID, ShipClassSystem.choose_order(flagship.id, ShipClass.WHALER)
	)).contains("navire amiral")
	assert_str(ShipClass.name_of(flagship)).is_equal("Frégate")
	assert_float(_balance.max_hull_of(flagship)).is_equal(_balance.max_hull)


func test_each_class_fires_half_its_guns_at_once() -> void:
	var expected: Dictionary[int, int] = {
		ShipClass.SMALL: 3, ShipClass.FRIGATE: 8, ShipClass.GALLEON: 8,
		ShipClass.SHIP_OF_THE_LINE: 15, ShipClass.WHALER: 4,
	}
	for ship_class: int in expected:
		var ship: Ship = _state.add_ship(FRENCH_ID, Vector2(600, 0), 0.0, ship_class)
		var target: Ship = _state.add_ship(PIRATE_ID, Vector2(600, 20))
		_simulation.take_events(FRENCH_ID)
		_simulation.advance(Simulation.STEP)
		var landed: Array[MatchEvent] = _simulation.take_events(FRENCH_ID).filter(
			func(event: MatchEvent) -> bool:
				return event.type == BroadsideSystem.LANDED and event.data["target_id"] == target.id
		)
		assert_int(landed.size()).is_equal(1)
		assert_int((landed[0].data["places"] as PackedVector2Array).size()).is_equal(
			expected[ship_class]
		)
		_state.ships.erase(ship.id)
		_state.ships.erase(target.id)


## Sinon personne n'aurait le temps d'aborder un navire affaibli.
func test_no_broadside_sinks_a_ship_above_half_its_hull() -> void:
	var small: Ship = _small(FRENCH_ID, Vector2(600, 0))
	for ship_class: int in ShipClass.CHOICES:
		var ship: Ship = _state.add_ship(PIRATE_ID, Vector2(900, 0), 0.0, ship_class)
		assert_float(TestBalance.volley(_balance, ship)).is_less_equal(
			_balance.max_hull_of(small) * _balance.boarding_hull_ratio
		)


func test_a_boarded_ship_keeps_its_class() -> void:
	_balance.boarding_hull_ratio = 1.1
	var prey: Ship = _state.add_ship(FRENCH_ID, Vector2(600, 0), 0.0, ShipClass.GALLEON)
	var pirate: Ship = _view(PIRATE_ID).own_ships()[0]
	_state.ships[pirate.id].position = Vector2(600, 6)
	_simulation.submit(PIRATE_ID, BoardingSystem.board_order([pirate.id], prey.id))
	_simulation.advance(4.0)
	assert_int(prey.owner_id).is_equal(PIRATE_ID)
	assert_int(_view(FRENCH_ID).ships[prey.id].ship_class).is_equal(ShipClass.GALLEON)


func test_a_lost_small_ship_costs_much_less_than_a_big_one() -> void:
	var small: int = _total(_balance.ship_cost)
	assert_int(small * 3).is_less_equal(small + _total(_balance.class_cost))


## Avec les seuls canons courts, la frégate ne gagne plus de loin contre un vaisseau de
## ligne : elle ne peut que le fuir. Les canons longs arrivent avec #438.
func test_each_class_has_its_place() -> void:
	var fast: float = _balance.class_stats[ShipClass.FRIGATE].speed
	assert_float(fast).is_greater(_balance.class_stats[ShipClass.SHIP_OF_THE_LINE].speed * 1.5)
	for pair: Array in [
		[ShipClass.SHIP_OF_THE_LINE, ShipClass.GALLEON],
		[ShipClass.GALLEON, ShipClass.FRIGATE],
		[ShipClass.FRIGATE, ShipClass.WHALER],
	]:
		var classes: Array[int] = []
		classes.assign(pair)
		var wins: Array[int] = Duel.fight_all(Faction.FRENCH, Faction.FRENCH, _balance, classes)
		print("Duels %s contre %s : %d à %d" % [
			ShipClass.NAMES[classes[0]], ShipClass.NAMES[classes[1]], wins[0], wins[1],
		])
		assert_int(wins[0]).is_greater(wins[1])


func _small(player_id: int, place: Vector2) -> Ship:
	return _state.add_ship(player_id, place, 0.0, ShipClass.SMALL)


func _total(cost: Dictionary[int, int]) -> int:
	return cost.values().reduce(func(sum: int, count: int) -> int: return sum + count, 0)


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())
