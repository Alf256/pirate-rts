extends GdUnitTestSuite
## Réparation payante. Le port français est à l'origine, le pirate à (0, 900).

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2

var _balance: Balance
var _simulation: Simulation


func before_test() -> void:
	_balance = TestBalance.free_wood()
	_balance.storm_count = 0
	_balance.starting_wood = 0
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(20, 0), Vector2(20, 900)],
		_balance.target_score, SeaMap.open_sea(), [Vector2.ZERO, Vector2(0, 900)]
	), _balance)


func test_a_full_repair_costs_the_price_shown() -> void:
	for player_id: int in [FRENCH_ID, PIRATE_ID]:
		_damage(player_id, _balance.repair_hull * 1.5)
		_give_wood(player_id, 3)
		var price: Dictionary[int, int] = _simulation.view_for(player_id).balance().repair_price(
			_ship(player_id)
		)
		assert_int(price[Goods.WOOD]).is_equal(2)
		assert_str(_repair(player_id)).is_empty()
	_simulation.advance(_balance.repair_hull * 1.5 / _balance.paid_repair_per_second + 1.0)
	for player_id: int in [FRENCH_ID, PIRATE_ID]:
		assert_float(_ship(player_id).hull).is_equal(_full_hull(player_id))
		assert_bool(_ship(player_id).is_repair_ordered).is_false()
		assert_int(_wood(player_id)).is_equal(1)


func test_an_interrupted_repair_only_costs_what_was_repaired() -> void:
	_damage(FRENCH_ID, _balance.repair_hull * 2.0)
	_give_wood(FRENCH_ID, 3)
	_repair(FRENCH_ID)
	_simulation.advance(_balance.repair_hull / _balance.paid_repair_per_second * 0.5)
	_simulation.submit(FRENCH_ID, MovementSystem.move_order([_ship(FRENCH_ID).id], Vector2(300, 0)))
	_simulation.advance(10.0)
	assert_int(_wood(FRENCH_ID)).is_equal(2)
	assert_float(_ship(FRENCH_ID).repair_credit).is_equal_approx(_balance.repair_hull * 0.5, 1.0)
	# Le bois entamé sert à la suite : en tout, pas un de plus que sans interruption.
	assert_str(_repair(FRENCH_ID)).is_empty()
	_simulation.advance(90.0)
	assert_float(_ship(FRENCH_ID).hull).is_equal(_full_hull(FRENCH_ID))
	assert_int(_wood(FRENCH_ID)).is_equal(1)


func test_a_distant_ship_goes_to_its_nearest_port_first() -> void:
	_simulation._state.ships[1].position = Vector2(200, 0)
	_damage(FRENCH_ID, 20.0)
	_give_wood(FRENCH_ID, 1)
	_repair(FRENCH_ID)
	_simulation.advance(5.0)
	assert_int(_wood(FRENCH_ID)).is_equal(1)
	assert_bool(_ship(FRENCH_ID).is_repairing).is_false()
	_simulation.advance(40.0)
	assert_float(_ship(FRENCH_ID).hull).is_equal(_full_hull(FRENCH_ID))
	assert_int(_wood(FRENCH_ID)).is_equal(0)


func test_repair_is_refused_when_useless_or_unpayable() -> void:
	assert_str(_repair(FRENCH_ID)).contains("intacte")
	_damage(FRENCH_ID, 20.0)
	assert_str(_repair(FRENCH_ID)).contains("bois")


func test_without_goods_the_free_repair_goes_on_very_slowly() -> void:
	_damage(FRENCH_ID, _balance.repair_hull * 2.0)
	_give_wood(FRENCH_ID, 1)
	_repair(FRENCH_ID)
	_simulation.advance(_balance.repair_hull / _balance.paid_repair_per_second + 1.0)
	var hull: float = _ship(FRENCH_ID).hull
	assert_float(hull).is_less(_full_hull(FRENCH_ID) - _balance.repair_hull * 0.9)
	_simulation.advance(10.0)
	assert_float(_ship(FRENCH_ID).hull - hull).is_equal_approx(
		_balance.port_repair_per_second * 10.0, 0.1
	)
	assert_bool(_ship(FRENCH_ID).is_repair_ordered).is_false()


func test_an_enemy_does_not_learn_what_was_paid() -> void:
	_damage(FRENCH_ID, 100.0)
	_give_wood(FRENCH_ID, 1)
	_repair(FRENCH_ID)
	_simulation._state.ships[2].position = Vector2(80, 0)
	_simulation.advance(1.0)
	var seen: Ship = PlayerView.from_dict(_simulation.view_for(PIRATE_ID).to_dict()).ships[1]
	assert_bool(seen.is_repairing).is_true()
	assert_bool(seen.is_repair_ordered).is_false()
	assert_float(seen.repair_credit).is_equal(0.0)


func test_the_fleet_grows_from_three_to_six_ships() -> void:
	assert_int(_balance.tiers[0].max_ships).is_equal(3)
	var previous: int = 0
	for tier: Balance.Tier in _balance.tiers:
		assert_int(tier.max_ships).is_between(previous, 6)
		previous = tier.max_ships
	assert_int(previous).is_equal(6)


## Sinon, un joueur qui n'a qu'un port neuf ne pourrait jamais payer.
func test_a_single_new_port_can_hold_the_price_of_a_ship() -> void:
	for goods: int in _balance.ship_cost:
		assert_int(_balance.ship_cost[goods]).is_less_equal(_balance.max_stockpile)


func _damage(player_id: int, amount: float) -> void:
	_simulation._state.ships[player_id].hull = _full_hull(player_id) - amount


func _give_wood(player_id: int, count: int) -> void:
	for unit: int in count:
		_simulation._state.ports_of(player_id)[0].add_goods(Goods.WOOD)


func _wood(player_id: int) -> int:
	return Cost.available(_simulation.view_for(player_id).own_ports(), Goods.WOOD)


func _repair(player_id: int) -> String:
	return _simulation.submit(player_id, RepairSystem.repair_order([player_id]))


func _ship(player_id: int) -> Ship:
	return _simulation.view_for(player_id).ships[player_id]


## Chaque type de navire a sa propre coque.
func _full_hull(player_id: int) -> float:
	return _balance.max_hull_of(_ship(player_id))
