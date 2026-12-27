extends GdUnitTestSuite
## Comptoir commercial : commandes de la métropole, et navire marchand qui vient d'Europe
## les chercher contre de l'or. Le port du joueur 1 est à l'origine.

const FRENCH_ID: int = 1
const SPANISH_ID: int = 2
const PIRATE_ID: int = 3
const FACTIONS: Array[int] = [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]
const PORTS: Array[Vector2] = [Vector2.ZERO, Vector2(0, 900), Vector2(0, -900)]
const HARVESTED: Array[int] = [Goods.FURS, Goods.GOLD, Goods.STONE]
const PLACE: Vector2 = Vector2(15, 0)
const PLENTY: int = 20
const LONG_TRIP: float = 600.0

var _balance: Balance
var _simulation: Simulation


func before_test() -> void:
	_balance = TestBalance.same_ships()
	_balance.storm_count = 0
	_balance.wind_effect = 0.0
	_balance.port_cannon_damage = 0.0
	var ships: Array[Vector2] = []
	for port: Vector2 in PORTS:
		ships.append(port + Vector2(-40, 0))
	_simulation = TestFleet.without_flagships(Simulation.new(MatchConfig.create(
		FACTIONS, ships, 5000, TestMaps.open_sea_with(HARVESTED, PORTS), PORTS
	), _balance))
	for player_id: int in [FRENCH_ID, SPANISH_ID, PIRATE_ID]:
		_port(player_id).stockpile = {
			Goods.FURS: PLENTY, Goods.STONE: PLENTY, Goods.WOOD: PLENTY,
		}


func test_only_the_french_and_the_spanish_build_one() -> void:
	for player_id: int in [FRENCH_ID, SPANISH_ID]:
		assert_str(_build(player_id)).is_empty()
	assert_str(_build(PIRATE_ID)).contains("autre camp")
	TestMaps.finish_works(_simulation)
	for player_id: int in [FRENCH_ID, SPANISH_ID]:
		assert_array(_port(player_id).buildings).is_equal([Building.TRADING_POST])
		assert_str(_build(player_id)).contains("déjà")
		assert_object(_port(player_id).commission).is_not_null()
	assert_int(_balance.building_cost(Building.TRADING_POST).values().max()).is_less_equal(
		_balance.stockpile_limit(1)
	)


func test_an_offer_asks_for_what_the_player_can_provide() -> void:
	_open(FRENCH_ID)
	var asked: Array[int] = []
	for _offer: int in 30:
		var commission: Commission = _port(FRENCH_ID).commission
		assert_int(commission.goods).is_not_equal(Goods.GOLD)
		assert_array(_port(FRENCH_ID).offered_goods()).contains([commission.goods])
		assert_int(commission.count).is_between(2, 4)
		assert_int(commission.gold).is_equal(commission.count + 1)
		if not asked.is_empty():
			assert_int(commission.goods).is_not_equal(asked[-1])
		asked.append(commission.goods)
		assert_str(_submit(TradingPostSystem.decline_order(_port(FRENCH_ID).id))).is_empty()
		_simulation.advance(_balance.commission_delay - 1.0)
		assert_object(_port(FRENCH_ID).commission).is_null()
		assert_float(_view(FRENCH_ID).ports[_port(FRENCH_ID).id].commission_wait).is_between(0.5, 1.5)
		_simulation.advance(1.5)
	for goods: int in [Goods.FURS, Goods.STONE, Goods.WOOD]:
		assert_array(asked).contains([goods])


func test_an_upgraded_trading_post_earns_more_gold() -> void:
	for level: int in [1, 2, 3]:
		_open(FRENCH_ID, level)
		var commission: Commission = _port(FRENCH_ID).commission
		assert_int(commission.gold).is_equal(
			commission.count + _balance.trading_post_profit[level - 1]
		)


func test_each_colony_has_its_own_commission() -> void:
	_open(FRENCH_ID)
	var other: Port = _state().add_port(FRENCH_ID, Vector2(-300, 0))
	other.stockpile = {Goods.RUM: 3}
	other.add_building(Building.TRADING_POST, other.position + PLACE)
	_simulation.take_events(FRENCH_ID)
	_simulation.advance(0.1)
	assert_object(_port(FRENCH_ID).commission).is_not_null()
	assert_int(other.commission.goods).is_equal(Goods.RUM)
	var offered: Array[MatchEvent] = _simulation.take_events(FRENCH_ID).filter(
		func(event: MatchEvent) -> bool: return event.type == TradingPostSystem.OFFERED
	)
	assert_str(offered[0].data["port_name"]).is_equal(other.port_name)
	# Refuser l'une ne touche pas à l'autre.
	_submit(TradingPostSystem.decline_order(_port(FRENCH_ID).id))
	assert_object(_port(FRENCH_ID).commission).is_null()
	assert_object(other.commission).is_not_null()


func test_a_commission_never_asks_more_than_its_colony_can_gather() -> void:
	# Rien à exploiter autour : elle n'a que son stock.
	var other: Port = _state().add_port(FRENCH_ID, Vector2(-300, 0))
	other.harvestable.clear()
	other.add_building(Building.TRADING_POST, other.position + PLACE)
	other.stockpile = {Goods.RUM: 1}
	_simulation.advance(0.1)
	assert_object(other.commission).is_null()
	other.stockpile = {Goods.RUM: 2}
	for _offer: int in 10:
		_simulation.advance(0.1)
		assert_int(other.commission.count).is_equal(2)
		_submit(TradingPostSystem.decline_order(other.id))
		other.commission_wait = 0.0
	# Le stock d'un port neuf ne tient que 3 cargaisons.
	other.stockpile = {}
	other.harvestable.assign([Goods.STONE])
	for _offer: int in 10:
		_simulation.advance(0.1)
		assert_int(other.commission.count).is_less_equal(other.stockpile_limit(_balance))
		_submit(TradingPostSystem.decline_order(other.id))
		other.commission_wait = 0.0


func test_a_commission_is_paid_by_its_own_colony() -> void:
	var other: Port = _state().add_port(FRENCH_ID, Vector2(-300, 0))
	other.stockpile = {Goods.FURS: 2}
	_port(FRENCH_ID).stockpile = {Goods.FURS: 1}
	_open(FRENCH_ID)
	_ask(FRENCH_ID, Goods.FURS, 3)
	assert_str(_accept(FRENCH_ID)).is_equal("Il manque 2 fourrures")
	_port(FRENCH_ID).stockpile = {Goods.FURS: 3}
	assert_str(_accept(FRENCH_ID)).is_empty()
	assert_int(_port(FRENCH_ID).stock_of(Goods.FURS)).is_equal(0)
	assert_int(other.stock_of(Goods.FURS)).is_equal(2)
	assert_str(_accept(FRENCH_ID)).contains("déjà en route")
	assert_str(_submit(TradingPostSystem.decline_order(_port(FRENCH_ID).id))).contains("déjà en route")
	assert_str(_submit(TradingPostSystem.accept_order(_port(SPANISH_ID).id))).contains("pas à vous")
	assert_str(_submit(TradingPostSystem.accept_order(other.id))).contains("Aucune commande")


func test_the_ship_comes_from_europe_leaves_its_gold_and_goes_back_loaded() -> void:
	var trader: Ship = _send(FRENCH_ID, Goods.FURS, 3)
	assert_bool(VoyageSystem.is_at_europe_edge(_state(), trader)).is_true()
	assert_array(trader.hold).is_equal([Goods.GOLD, Goods.GOLD, Goods.GOLD, Goods.GOLD])
	assert_int(_port(FRENCH_ID).stock_of(Goods.FURS)).is_equal(PLENTY - 3)
	var port: Port = _port(FRENCH_ID)
	_advance_until(func() -> bool: return port.stock_of(Goods.GOLD) > 0)
	# Pas avant d'être à quai, puis tout d'un coup, même au-delà de la limite.
	assert_float(trader.position.distance_to(port.position)).is_between(
		_balance.port_loading_range - 2.0, _balance.port_loading_range
	)
	assert_int(port.stock_of(Goods.GOLD)).is_equal(4)
	assert_int(port.stock_of(Goods.GOLD)).is_greater(port.stockpile_limit(_balance))
	assert_array(trader.hold).is_equal([Goods.FURS, Goods.FURS, Goods.FURS])
	assert_object(port.commission).is_null()
	assert_array(_events(FRENCH_ID)).contains([TradingPostSystem.DELIVERED])
	var quay: Vector2 = trader.position
	_simulation.advance(_balance.trader_quay_time - 1.0)
	assert_vector(trader.position).is_equal_approx(quay, Vector2(0.5, 0.5))
	assert_int(_state().players[FRENCH_ID].score).is_equal(0)
	_advance_until(func() -> bool: return not _state().ships.has(trader.id))
	assert_bool(VoyageSystem.is_at_europe_edge(_state(), trader)).is_true()
	assert_dict(_state().voyages).is_empty()
	assert_int(_state().players[FRENCH_ID].score).is_equal(60)
	assert_int(port.stock_of(Goods.FURS)).is_equal(PLENTY - 3)
	assert_object(port.commission).is_not_null()


func test_a_commission_earns_its_points_once_when_the_ship_leaves_the_quay(
	count: int, points: int, _test_parameters := [[2, 50], [3, 60], [4, 70]]
) -> void:
	var trader: Ship = _send(FRENCH_ID, Goods.FURS, count)
	_deliver(trader)
	_simulation.take_events(FRENCH_ID)
	_simulation.advance(_balance.trader_quay_time + 1.0)
	assert_int(_state().players[FRENCH_ID].score).is_equal(points)
	var shipped: Array[MatchEvent] = _simulation.take_events(FRENCH_ID).filter(
		func(event: MatchEvent) -> bool: return event.type == TradingPostSystem.SHIPPED
	)
	assert_int(shipped.size()).is_equal(1)
	assert_int(shipped[0].data["points"]).is_equal(points)
	# Coulé ensuite, il ne reprend ni ne redonne rien.
	trader.hull = 0.0
	_simulation.advance(1.0)
	assert_int(_state().players[FRENCH_ID].score).is_equal(points)
	assert_array(_events(SPANISH_ID)).not_contains([TradingPostSystem.SHIPPED])


func test_a_ship_sunk_at_the_quay_earns_nothing() -> void:
	var trader: Ship = _send(FRENCH_ID, Goods.FURS, 3)
	_deliver(trader)
	trader.hull = 0.0
	_simulation.advance(_balance.trader_quay_time + 1.0)
	assert_int(_state().players[FRENCH_ID].score).is_equal(0)


func test_nobody_commands_the_ship_and_it_takes_no_place_in_the_fleet() -> void:
	var trader: Ship = _send(FRENCH_ID, Goods.FURS, 3)
	var enemy: Ship = _ship(SPANISH_ID)
	enemy.position = trader.position + Vector2(-60, 0)
	var ids: Array[int] = [trader.id]
	for order: Order in [
		MovementSystem.move_order(ids, Vector2(50, 50)),
		AttackSystem.attack_order(ids, enemy.id),
		LoadingSystem.load_order(ids, _port(FRENCH_ID).id, Goods.FURS),
		NamingSystem.rename_order(trader.id, "À moi"),
	] as Array[Order]:
		assert_str(_submit(order)).contains("métropole")
		assert_str(_simulation.submit(SPANISH_ID, order)).contains("pas à vous")
	var view: PlayerView = _view(FRENCH_ID)
	assert_bool(view.ships[trader.id].is_trader).is_true()
	assert_int(view.own_ships().size()).is_equal(1)
	assert_int(view.fleet_size()).is_equal(1)
	assert_int(_state().fleet_size(FRENCH_ID)).is_equal(1)
	# Il ne remplace pas non plus le navire de secours.
	_state().ships.erase(_ship(FRENCH_ID).id)
	_simulation.advance(0.1)
	assert_bool(_ship(FRENCH_ID).is_rescue).is_true()


func test_others_see_the_ship_within_sight_only_and_never_the_commission() -> void:
	var trader: Ship = _send(FRENCH_ID, Goods.FURS, 3)
	assert_dict(_view(SPANISH_ID).ships).not_contains_keys([trader.id])
	assert_object(_view(SPANISH_ID).ports[_port(FRENCH_ID).id].commission).is_null()
	assert_int(_view(FRENCH_ID).ports[_port(FRENCH_ID).id].commission.ship_id).is_equal(trader.id)
	_ship(SPANISH_ID).position = trader.position + Vector2(-60, 0)
	assert_bool(_view(SPANISH_ID).ships[trader.id].is_trader).is_true()
	for type: StringName in _events(SPANISH_ID):
		assert_str(type).not_contains("commission")


func test_sunk_on_the_way_in_the_gold_is_lost_and_the_player_is_refunded() -> void:
	var trader: Ship = _send(FRENCH_ID, Goods.FURS, 3)
	_simulation.advance(5.0)
	trader.hull = 0.0
	_simulation.advance(0.1)
	assert_int(_port(FRENCH_ID).stock_of(Goods.FURS)).is_equal(PLENTY)
	assert_int(_port(FRENCH_ID).stock_of(Goods.GOLD)).is_equal(0)
	assert_object(_port(FRENCH_ID).commission).is_null()
	assert_array(_events(FRENCH_ID)).contains([TradingPostSystem.LOST])
	_simulation.advance(_balance.commission_delay)
	assert_object(_port(FRENCH_ID).commission).is_not_null()


func test_sunk_on_the_way_back_only_the_load_is_lost() -> void:
	var trader: Ship = _send(FRENCH_ID, Goods.FURS, 3)
	_deliver(trader)
	trader.hull = 0.0
	_simulation.advance(0.1)
	assert_int(_port(FRENCH_ID).stock_of(Goods.FURS)).is_equal(PLENTY - 3)
	assert_int(_port(FRENCH_ID).stock_of(Goods.GOLD)).is_equal(4)
	assert_array(_events(FRENCH_ID)).not_contains([TradingPostSystem.LOST])


func test_pirates_board_it_like_any_other_ship() -> void:
	for is_loaded: bool in [false, true]:
		before_test()
		_state().players[PIRATE_ID].max_ships = 4
		var trader: Ship = _send(FRENCH_ID, Goods.FURS, 3)
		if is_loaded:
			_deliver(trader)
		var pirate: Ship = _ship(PIRATE_ID)
		pirate.position = trader.position + Vector2(3, 0)
		trader.hull = 1.0
		_simulation.submit(PIRATE_ID, BoardingSystem.board_order([pirate.id], trader.id))
		_advance_until(func() -> bool: return trader.owner_id == PIRATE_ID)
		var loads: int = 3 if is_loaded else 4
		assert_int(_state().players[PIRATE_ID].score).is_equal(
			_balance.boarding_points + loads * _balance.stolen_cargo_points
		)
		_simulation.advance(0.1)
		assert_int(_port(FRENCH_ID).stock_of(Goods.FURS)).is_equal(PLENTY - (3 if is_loaded else 0))
		assert_int(_port(FRENCH_ID).stock_of(Goods.GOLD)).is_equal(4 if is_loaded else 0)
		# Il sert maintenant les pirates.
		assert_int(_state().fleet_size(PIRATE_ID)).is_equal(2)
		assert_str(_simulation.submit(
			PIRATE_ID, MovementSystem.move_order([trader.id], Vector2(300, 300))
		)).is_empty()


func test_losing_the_trading_post_or_the_port_refunds_and_turns_the_ship_back() -> void:
	for is_port_lost: bool in [false, true]:
		before_test()
		_port(FRENCH_ID).stockpile = {Goods.FURS: 3}
		var trader: Ship = _send(FRENCH_ID, Goods.FURS, 3)
		var port: Port = _port(FRENCH_ID)
		_simulation.advance(10.0)
		if is_port_lost:
			_state().transfer_port(port, SPANISH_ID)
		else:
			port.remove_building(0)
			_simulation.advance(0.1)
		assert_object(port.commission).is_null()
		assert_int(port.stock_of(Goods.FURS)).is_equal(3)
		_simulation.advance(0.1)
		# Le nouveau propriétaire a sa propre commande, sans rapport avec ce navire.
		assert_bool(port.commission != null).is_equal(is_port_lost)
		_advance_until(func() -> bool: return not _state().ships.has(trader.id))
		assert_int(trader.hold.size()).is_equal(4)
		assert_int(port.stock_of(Goods.GOLD)).is_equal(0)


func test_a_ship_already_loaded_leaves_whatever_happens_to_the_port() -> void:
	var trader: Ship = _send(FRENCH_ID, Goods.FURS, 3)
	_deliver(trader)
	_state().transfer_port(_port(FRENCH_ID), SPANISH_ID)
	_advance_until(func() -> bool: return not _state().ships.has(trader.id))
	assert_array(trader.hold).is_equal([Goods.FURS, Goods.FURS, Goods.FURS])


func test_a_sunk_trader_refunds_the_colony_that_paid() -> void:
	var other: Port = _state().add_port(FRENCH_ID, Vector2(-300, 0))
	_port(FRENCH_ID).stockpile = {Goods.FURS: 3}
	var trader: Ship = _send(FRENCH_ID, Goods.FURS, 3)
	trader.hull = 0.0
	_simulation.advance(0.1)
	assert_int(_port(FRENCH_ID).stock_of(Goods.FURS)).is_equal(3)
	assert_dict(other.stockpile).is_empty()


func test_a_trading_post_taken_by_pirates_stays_closed() -> void:
	_open(FRENCH_ID)
	var port: Port = _port(FRENCH_ID)
	_state().transfer_port(port, PIRATE_ID)
	_simulation.advance(_balance.commission_delay * 2.0)
	assert_object(port.commission).is_null()


func test_the_ship_keeps_going_while_its_player_is_absent() -> void:
	var trader: Ship = _send(FRENCH_ID, Goods.FURS, 3)
	_simulation.advance(2.0)
	_simulation.set_absent(FRENCH_ID, true)
	_deliver(trader)
	assert_int(_port(FRENCH_ID).stock_of(Goods.GOLD)).is_equal(4)


func _state() -> Match:
	return _simulation._state


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())


func _port(player_id: int) -> Port:
	return _state().ports_of(player_id)[0]


## Le navire que le joueur commande.
func _ship(player_id: int) -> Ship:
	for ship: Ship in _state().ships.values():
		if ship.owner_id == player_id and not ship.is_trader:
			return ship
	return null


func _submit(order: Order) -> String:
	return _simulation.submit(FRENCH_ID, order)


func _accept(player_id: int) -> String:
	return _simulation.submit(player_id, TradingPostSystem.accept_order(_port(player_id).id))


func _build(player_id: int) -> String:
	return _simulation.submit(player_id, BuildingSystem.build_order(
		_port(player_id).id, Building.TRADING_POST, _port(player_id).position + PLACE
	))


## Pose un comptoir de ce niveau et attend sa première commande.
func _open(player_id: int, level: int = 1) -> void:
	var port: Port = _port(player_id)
	while not port.buildings.is_empty():
		port.remove_building(0)
	_simulation.advance(0.1)
	port.add_building(Building.TRADING_POST, port.position + PLACE)
	port.building_levels[0] = level
	_simulation.advance(0.1)


## Remplace la commande tirée au hasard.
func _ask(player_id: int, goods: int, count: int) -> void:
	var commission: Commission = _port(player_id).commission
	commission.goods = goods
	commission.count = count
	commission.gold = count + 1


func _send(player_id: int, goods: int, count: int) -> Ship:
	_open(player_id)
	_ask(player_id, goods, count)
	assert_str(_accept(player_id)).is_empty()
	return _state().ships[_port(player_id).commission.ship_id]


func _deliver(trader: Ship) -> void:
	_advance_until(func() -> bool: return trader.trade_port_id == 0)


func _advance_until(is_done: Callable) -> void:
	var time: float = 0.0
	while not is_done.call() and time < LONG_TRIP:
		_simulation.advance(0.5)
		time += 0.5
	assert_bool(is_done.call()).is_true()


func _events(player_id: int) -> Array[StringName]:
	var types: Array[StringName] = []
	for event: MatchEvent in _simulation.take_events(player_id):
		types.append(event.type)
	return types
