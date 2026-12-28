extends GdUnitTestSuite
## Partie d'essai : attentes divisées et réserves pleines. Le joueur 1 est
## français, le 2 pirate.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2

var _balance: Balance
var _simulation: Simulation


func before_test() -> void:
	_balance = Balance.trial()
	_simulation = _create(_balance)


func test_waits_are_divided_by_three_but_fights_are_not() -> void:
	var usual := Balance.new()
	assert_float(_balance.harvest_time).is_equal(usual.harvest_time / 3.0)
	assert_float(_balance.building_time).is_equal(usual.building_time / 3.0)
	assert_float(_balance.ship_build_time).is_equal(usual.ship_build_time / 3.0)
	assert_float(_balance.voyage_time).is_equal(usual.voyage_time / 3.0)
	assert_float(_balance.gun_reload_time).is_equal(usual.gun_reload_time)


func test_ports_start_full_of_what_their_faction_can_get_without_stealing() -> void:
	var french: Port = _port(_simulation, FRENCH_ID)
	for goods: int in Goods.ALL:
		assert_int(french.stock_of(goods)).is_equal(Balance.TRIAL_RESERVE)
	assert_int(french.stockpile_limit(_balance)).is_greater(Balance.TRIAL_RESERVE)
	var pirate: Port = _port(_simulation, PIRATE_ID)
	for goods: int in Goods.ALL:
		assert_int(pirate.stock_of(goods)).is_equal(
			Balance.TRIAL_RESERVE if Goods.can_obtain(Faction.PIRATE, goods) else 0
		)


func test_every_building_can_be_built_at_once() -> void:
	for owner_id: int in [FRENCH_ID, PIRATE_ID]:
		var view: PlayerView = _simulation.view_for(owner_id)
		var port: Port = view.own_ports()[0]
		var taken: PackedVector2Array = []
		for building: int in [
			Building.SHIPYARD, Building.WAREHOUSE, Building.TOWER, Building.DISTILLERY,
			Building.CLOTH_WORKSHOP,
		]:
			var place: Variant = TestMaps.free_place(
				_balance, CaribbeanMap.create(), _simulation._state.felled, port.position,
				taken, building
			)
			assert_object(place).is_not_null()
			taken.append(place as Vector2)
			assert_str(_simulation.submit(owner_id, BuildingSystem.build_order(
				port.id, building, place as Vector2
			))).is_empty()
		TestMaps.finish_works(_simulation)
		assert_int(_port(_simulation, owner_id).buildings.size()).is_equal(5)


## Tous les bâtiments d'un camp et huit extensions, du premier au dernier niveau.
func test_the_reserve_pays_for_every_building_and_extension_at_the_last_level() -> void:
	for faction: int in [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]:
		var spent: Dictionary[int, int] = {}
		for level: int in range(1, Balance.MAX_LEVEL):
			_spend(spent, _balance.upgrade_cost(Building.NONE, level))
		for building: int in _buildings_of(faction):
			_spend(spent, _balance.building_cost(building))
			for level: int in range(1, Balance.MAX_LEVEL):
				_spend(spent, _balance.upgrade_cost(building, level))
		for extension: int in 8:
			for level: int in Balance.MAX_LEVEL:
				_spend(spent, _balance.extension_cost(level))
		for goods: int in spent:
			assert_int(spent[goods]).is_less_equal(Balance.TRIAL_RESERVE)


func test_an_ordinary_match_does_not_change() -> void:
	var ordinary: Simulation = _create(Balance.new())
	var port: Port = _port(ordinary, FRENCH_ID)
	assert_bool(ordinary._state.felled.is_empty()).is_true()
	assert_int(port.stock_of(Goods.WOOD)).is_equal(Balance.new().starting_wood)
	assert_bool(ordinary.view_for(FRENCH_ID).is_trial).is_false()


func test_each_player_starts_with_a_ship_of_every_class() -> void:
	for player_id: int in [FRENCH_ID, PIRATE_ID]:
		var view: PlayerView = _simulation.view_for(player_id)
		var classes: Array = view.own_ships().map(func(ship: Ship) -> int: return ship.ship_class)
		assert_array(classes).contains_exactly_in_any_order([
			ShipClass.NONE, ShipClass.SMALL, ShipClass.FRIGATE, ShipClass.GALLEON,
			ShipClass.SHIP_OF_THE_LINE, ShipClass.WHALER,
		])
		for ship: Ship in view.own_ships():
			assert_bool(_simulation._state.navigation.is_navigable(ship.position)).is_true()
			assert_str(_simulation.submit(player_id, MovementSystem.move_order(
				[ship.id], ship.position + Vector2(30, 0)
			))).is_empty()
	_simulation.advance(5.0)
	assert_int(_simulation.view_for(FRENCH_ID).own_ships().size()).is_equal(6)


func test_these_ships_leave_the_usual_room_to_build() -> void:
	var usual: Simulation = _create(Balance.new())
	for player_id: int in [FRENCH_ID, PIRATE_ID]:
		var view: PlayerView = _simulation.view_for(player_id)
		var before: PlayerView = usual.view_for(player_id)
		assert_int(view.players[player_id].max_ships - view.fleet_size()).is_equal(
			before.players[player_id].max_ships - before.fleet_size()
		)
		# Ce que voit l'adversaire ne trahit rien.
		var other: PlayerView = _simulation.view_for(3 - player_id)
		assert_int(other.players[player_id].max_ships).is_equal(view.players[player_id].max_ships)
	assert_int(usual.view_for(FRENCH_ID).own_ships().size()).is_equal(1)


func test_islanders_start_with_canoes_only() -> void:
	var map: SeaMap = CaribbeanMap.create()
	var simulation := Simulation.new(MatchConfig.create(
		[Faction.ISLANDER, Faction.PIRATE], map.start_positions.slice(0, 2), 1000, map,
		map.start_ports.slice(0, 2)
	), _balance)
	var ships: Array[Ship] = simulation.view_for(1).own_ships()
	assert_array(ships.map(func(ship: Ship) -> int: return ship.ship_class)).contains_exactly([
		ShipClass.NONE, ShipClass.SMALL,
	])
	for ship: Ship in ships:
		assert_bool(ship.is_pirogue()).is_true()
	assert_int(simulation.view_for(2).own_ships().size()).is_equal(6)
	for seen_by: int in [1, 2]:
		assert_int(simulation.view_for(seen_by).players[1].max_ships).is_equal(
			_balance.tier_for(0).max_ships + 1
		)


func test_whales_live_less_than_a_minute_from_every_starting_port() -> void:
	var map: SeaMap = CaribbeanMap.create()
	var simulation: Simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.SPANISH, Faction.PIRATE], map.start_positions.slice(0, 3),
		1000, map, map.start_ports.slice(0, 3)
	), _balance)
	var state: Match = simulation._state
	for player_id: int in [1, 2, 3]:
		var whaler: Ship = state.ships.values().filter(func(ship: Ship) -> bool:
			return ship.owner_id == player_id and ship.ship_class == ShipClass.WHALER
		)[0]
		var shortest: float = INF
		for pod: WhalePod in state.pods:
			var length: float = 0.0
			var from: Vector2 = whaler.position
			for step: Vector2 in state.navigation.find_route(whaler.position, pod.home):
				length += from.distance_to(step)
				from = step
			shortest = minf(shortest, length)
		assert_float(shortest / _balance.ship_speed).is_less(60.0)
	simulation.advance(0.1)
	assert_int(state.pods.size()).is_equal(_balance.whale_pods)


func test_players_are_told_so_that_they_see_the_right_durations() -> void:
	var view: PlayerView = PlayerView.from_dict(_simulation.view_for(FRENCH_ID).to_dict())
	assert_bool(view.is_trial).is_true()
	assert_float(view.balance().building_time).is_equal(_balance.building_time)


func _create(balance: Balance) -> Simulation:
	var map: SeaMap = CaribbeanMap.create()
	return Simulation.new(
		MatchConfig.create(
			[Faction.FRENCH, Faction.PIRATE],
			[map.start_positions[0], map.start_positions[2]],
			1000, map,
			[map.start_ports[0], map.start_ports[2]]
		),
		balance
	)


func _port(simulation: Simulation, owner_id: int) -> Port:
	return simulation.view_for(owner_id).own_ports()[0]


func _buildings_of(faction: int) -> Array[int]:
	var buildings: Array[int] = []
	buildings.assign(Building.NAMES.keys().filter(func(building: int) -> bool:
		return Building.UNIQUE.get(building, faction) == faction
	))
	return buildings


func _spend(spent: Dictionary[int, int], cost: Dictionary[int, int]) -> void:
	for goods: int in cost:
		spent[goods] = spent.get(goods, 0) + cost[goods]
