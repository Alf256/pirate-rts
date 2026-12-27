extends GdUnitTestSuite
## Échange entre un navire à quai et un port de son joueur.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const FRENCH_PORT: Vector2 = Vector2.ZERO
const PIRATE_PORT: Vector2 = Vector2(840, 0)

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _ship: Ship
var _port: Port


func before_test() -> void:
	_balance = TestBalance.endless_day()
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(60, 0), Vector2(900, 0)],
		_balance.target_score, SeaMap.open_sea(), [FRENCH_PORT, PIRATE_PORT]
	), _balance)
	_simulation.advance(0.1)
	_state = _simulation._state
	_ship = _state.ships[1]
	_port = _state.ports_of(FRENCH_ID)[0]
	for goods: int in Goods.ALL:
		_port.stockpile[goods] = 1
	# Au-delà du bois gardé pour la première scierie.
	_port.stockpile[Goods.WOOD] = _balance.sawmill_cost[Goods.WOOD] + 1


func test_a_ship_sails_to_the_port_and_stays_until_its_next_order() -> void:
	assert_str(_take(Goods.GOLD)).contains("pas à quai")
	assert_str(_dock()).is_empty()
	assert_str(_take(Goods.GOLD)).contains("pas à quai")
	_simulation.advance(20.0)
	assert_bool(_ship.has_destination).is_false()
	assert_int(_view(FRENCH_ID).ships[_ship.id].exchange_port_id).is_equal(_port.id)
	assert_str(_take(Goods.GOLD)).is_empty()
	assert_array(_ship.hold).is_equal([Goods.GOLD])
	_simulation.submit(FRENCH_ID, MovementSystem.move_order([_ship.id], Vector2(5, 0)))
	assert_str(_drop(Goods.GOLD)).contains("pas à quai")


func test_every_goods_goes_aboard_and_back() -> void:
	_arrive()
	for goods: int in Goods.ALL:
		var stock: int = _port.stock_of(goods)
		assert_str(_take(goods)).is_empty()
		assert_array(_ship.hold).is_equal([goods])
		assert_int(_port.stock_of(goods)).is_equal(stock - 1)
		assert_str(_drop(goods)).is_empty()
		assert_array(_ship.hold).is_empty()
		assert_int(_port.stock_of(goods)).is_equal(stock)


func test_a_hold_takes_one_export_or_four_wood_stone_or_food() -> void:
	_arrive()
	_ship.modules = [ShipModule.LARGE_HOLD]
	_port.stockpile[Goods.STONE] = 9
	var places: int = _balance.holds_of(_ship)
	assert_str(_take(Goods.STONE)).is_empty()
	assert_int(_ship.used_holds(_balance)).is_equal(1)
	assert_int(_ship.room_for(_balance, Goods.STONE)).is_equal(places * 4 - 1)
	assert_int(_ship.room_for(_balance, Goods.GOLD)).is_equal(places - 1)
	assert_str(_take(Goods.STONE, true)).is_empty()
	assert_int(_ship.hold.size()).is_equal(mini(places * 4, 9))
	assert_str(_take(Goods.GOLD)).contains("pleine")


func test_what_the_port_lacks_keeps_or_cannot_store_is_refused() -> void:
	_arrive()
	_port.stockpile[Goods.RUM] = 0
	assert_str(_take(Goods.RUM)).contains("en stock")
	assert_str(_take(99)).is_not_empty()
	assert_str(_drop(Goods.GOLD)).contains("à bord")
	_port.stockpile[Goods.WOOD] = _balance.sawmill_cost[Goods.WOOD]
	assert_str(_take(Goods.WOOD)).is_not_empty()
	_ship.hold = [Goods.GOLD]
	_port.stockpile[Goods.GOLD] = _port.stockpile_limit(_balance)
	assert_str(_drop(Goods.GOLD)).contains("pleines")
	assert_str(_drop(Goods.NONE)).contains("pleines")


func test_everything_aboard_is_dropped_at_once() -> void:
	_arrive()
	_ship.hold = [Goods.FOOD, Goods.FOOD, Goods.GOLD]
	assert_str(_drop(Goods.NONE)).is_empty()
	assert_array(_ship.hold).is_empty()
	assert_int(_port.stock_of(Goods.FOOD)).is_equal(3)
	assert_int(_port.stock_of(Goods.GOLD)).is_equal(2)


func test_a_pirate_supplies_its_colony_but_never_a_foe() -> void:
	var port: Port = _state.ports_of(PIRATE_ID)[0]
	var ship: Ship = _state.add_ship(PIRATE_ID, port.position + Vector2(15, 0))
	assert_str(_simulation.submit(
		PIRATE_ID, ExchangeSystem.dock_order([ship.id], _port.id)
	)).contains("pas à vous")
	ship.hold = [Goods.STONE]
	var stone: int = port.stock_of(Goods.STONE)
	_simulation.submit(PIRATE_ID, ExchangeSystem.dock_order([ship.id], port.id))
	_simulation.advance(0.1)
	_simulation.submit(PIRATE_ID, ExchangeSystem.drop_order(ship.id, port.id, Goods.STONE))
	assert_int(port.stock_of(Goods.STONE)).is_equal(stone + 1)


func test_a_captured_port_ends_the_exchange() -> void:
	_arrive()
	_port.owner_id = PIRATE_ID
	assert_str(_take(Goods.GOLD)).contains("pas à vous")
	_simulation.advance(0.1)
	assert_int(_ship.exchange_port_id).is_equal(0)


## Elle trahirait ce que son propriétaire prépare.
func test_a_foe_does_not_know_who_exchanges() -> void:
	_arrive()
	assert_bool(_ship.to_dict(false).has("exchange_port_id")).is_false()
	assert_int(Ship.from_dict(_ship.to_dict(true)).exchange_port_id).is_equal(_port.id)


func _dock() -> String:
	return _simulation.submit(FRENCH_ID, ExchangeSystem.dock_order([_ship.id], _port.id))


func _arrive() -> void:
	_ship.position = Vector2(12, 0)
	_dock()
	_simulation.advance(0.1)


func _take(goods: int, is_all: bool = false) -> String:
	return _simulation.submit(
		FRENCH_ID, ExchangeSystem.take_order(_ship.id, _port.id, goods, is_all)
	)


func _drop(goods: int) -> String:
	return _simulation.submit(FRENCH_ID, ExchangeSystem.drop_order(_ship.id, _port.id, goods))


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())
