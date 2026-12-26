extends GdUnitTestSuite
## Chantiers livrés par charrettes. Sans île, on marche partout sauf dans les ports et les
## bâtiments : le joueur 1 est français, le 2 pirate.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const PLACE: Vector2 = Vector2(18, 18)
const OTHER_PLACE: Vector2 = Vector2(-18, -18)
const FIELD: Vector2 = Vector2(-45, 10)
const PLENTY: int = 40

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _port: Port


func before_test() -> void:
	_balance = TestBalance.free_wood()
	_balance.storm_count = 0
	_balance.port_cannon_soldiers_hit = 0.0
	var map := SeaMap.open_sea()
	map.deposits.append(Deposit.create(Goods.FOOD, FIELD))
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(0, -300), Vector2(900, -300)],
		1000, map, [Vector2.ZERO, Vector2(900, 0)]
	), _balance)
	_state = _simulation._state
	_state.settlers.clear()
	for port: Port in _state.ports.values():
		port.settlers_due = [9999.0]
	_port = _state.ports_of(FRENCH_ID)[0]
	for goods: int in Goods.ALL:
		_port.stockpile[goods] = PLENTY


func test_the_road_is_there_before_the_first_cart() -> void:
	assert_str(_build(PLACE)).is_empty()
	_simulation.advance(Simulation.STEP)
	assert_array(_port.road_to(PLACE)).is_not_empty()
	assert_array(_on_the_road()).has_size(1)


func test_each_unit_of_the_price_comes_by_cart_and_the_work_follows() -> void:
	_build(PLACE)
	var site: Worksite = _site()
	var price: Dictionary[int, int] = _balance.building_cost(Building.TOWER)
	assert_dict(site.price).is_equal(price)
	var total: int = Cost.units(price)
	var trips: int = 0
	var loaded: Dictionary[int, bool] = {}
	while not _state.worksites.is_empty():
		_simulation.advance(Simulation.STEP)
		for cart: SiteCart in _state.site_carts.values():
			var is_loaded: bool = cart.carried != Goods.NONE
			trips += int(is_loaded and not loaded.get(cart.id, false))
			loaded[cart.id] = is_loaded
		# Jamais plus de travail que ce qui est arrivé.
		assert_float(site.progress()).is_less_equal(
			Cost.units(site.brought) / float(total) + 0.001
		)
	assert_int(trips).is_equal(total)
	assert_dict(site.brought).is_equal(price)
	assert_bool(_port.has_building(Building.TOWER)).is_true()


## Celle des colons d'avant : le chemin du port au chantier, puis le travail.
func test_works_near_the_port_last_about_as_long_as_before() -> void:
	for building: int in [Building.TOWER, Building.DISTILLERY]:
		assert_str(_build(PLACE, building)).is_empty()
		var before: float = PLACE.length() / _balance.settlers_speed + _balance.building_time
		var start: float = _state.time
		TestMaps.finish_works(_simulation)
		assert_float(_state.time - start).is_between(before * 0.85, before * 1.25)
		_port.remove_building(0)


func test_a_better_port_has_more_carts() -> void:
	for level: int in range(1, Balance.MAX_LEVEL + 1):
		_port.level = level
		_simulation.advance(Simulation.STEP)
		assert_array(_state.site_carts_of(_port)).has_size(level + 1)


func test_several_sites_share_the_carts() -> void:
	_port.level = 3
	_build(PLACE, Building.DISTILLERY)
	_build(OTHER_PLACE, Building.TOWER)
	_simulation.advance(6.0)
	var served: Dictionary[int, int] = {}
	for cart: SiteCart in _on_the_road():
		served[cart.site_id] = served.get(cart.site_id, 0) + 1
	assert_array(served.values()).is_equal([2, 2])
	TestMaps.finish_works(_simulation)
	assert_array(_port.buildings).contains_exactly_in_any_order([
		Building.DISTILLERY, Building.TOWER,
	])


func test_an_attacked_cart_flees_with_its_load_and_the_site_waits() -> void:
	_port.level = 1
	_balance.site_carts[0] = 1
	_build(PLACE)
	var site: Worksite = _site()
	_simulation.advance(5.0)
	var cart: SiteCart = _on_the_road()[0]
	var walked: float = cart.walked
	var raiders: Soldiers = _state.add_soldiers(PIRATE_ID, cart.position + Vector2(8, 8))
	_simulation.advance(0.5)
	assert_bool(cart.is_fleeing()).is_true()
	assert_float(cart.walked).is_less(walked)
	assert_int(cart.carried).is_not_equal(Goods.NONE)
	_state.soldiers.erase(raiders.id)
	_simulation.advance(_balance.cart_shelter_time - 5.0)
	assert_bool(cart.is_outside()).is_false()
	assert_float(site.work_done).is_equal(0.0)
	assert_bool(site.is_working).is_false()
	# Rien n'est perdu : elle repart avec le même chargement.
	TestMaps.finish_works(_simulation)
	assert_bool(_port.has_building(Building.TOWER)).is_true()
	assert_dict(site.brought).is_equal(site.price)


func test_an_exploitation_and_an_upgrade_are_delivered_too() -> void:
	assert_str(_submit(OpeningSystem.open_order(_port.id, Goods.FOOD))).is_empty()
	_simulation.advance(Simulation.STEP)
	assert_array(_on_the_road()).has_size(1)
	assert_float(_on_the_road()[0].place.distance_to(FIELD)).is_less(0.1)
	TestMaps.finish_works(_simulation)
	assert_array(_port.opened).contains_exactly([Goods.FOOD])
	assert_str(_submit(UpgradeSystem.exploitation_order(_port.id, Goods.FOOD))).is_empty()
	_simulation.advance(_balance.cart_departure_gap + 0.2)
	assert_array(_on_the_road()).is_not_empty()
	TestMaps.finish_works(_simulation)
	assert_int(_port.opened_level(Goods.FOOD)).is_equal(2)


## Le dépôt est sur place.
func test_the_port_itself_needs_no_road() -> void:
	assert_str(_submit(UpgradeSystem.port_order(_port.id))).is_empty()
	_simulation.advance(5.0)
	assert_array(_on_the_road()).is_empty()
	assert_bool(_site().is_working).is_true()
	TestMaps.finish_works(_simulation)
	assert_int(_port.level).is_equal(2)


func test_a_place_no_cart_can_reach_is_refused() -> void:
	# Un anneau de bâtiments ferme le port.
	for index: int in 24:
		_port.add_building(Building.HOUSE, Vector2.from_angle(TAU * index / 24.0) * 20.0)
	assert_str(_build(Vector2(36, 0), Building.DISTILLERY)).contains("Aucune charrette")
	assert_dict(_state.worksites).is_empty()


func test_an_opponent_sees_the_carts_but_not_what_is_awaited() -> void:
	_state.add_soldiers(PIRATE_ID, PLACE + Vector2(60, 0))
	_build(PLACE)
	_simulation.advance(2.0)
	var seen: PlayerView = PlayerView.from_dict(_simulation.view_for(PIRATE_ID).to_dict())
	for cart: SiteCart in seen.site_carts.values():
		if cart.owner_id == PIRATE_ID:
			continue
		assert_bool(cart.is_outside()).is_true()
		assert_int(cart.site_id).is_equal(0)
	for site: Worksite in seen.worksites.values():
		assert_dict(site.price).is_empty()
		assert_dict(site.brought).is_empty()
	var own: PlayerView = PlayerView.from_dict(_simulation.view_for(FRENCH_ID).to_dict())
	assert_dict(own.worksites_of(_port.id)[0].price).is_not_empty()
	assert_dict(own.site_carts).has_size(2)


func test_a_captured_port_loses_its_works() -> void:
	_build(PLACE)
	_simulation.advance(2.0)
	_state.transfer_port(_port, PIRATE_ID)
	_simulation.advance(Simulation.STEP)
	assert_dict(_state.worksites).is_empty()
	for cart: SiteCart in _state.site_carts_of(_port):
		assert_int(cart.owner_id).is_equal(PIRATE_ID)


func _build(place: Vector2, building: int = Building.TOWER) -> String:
	return _submit(BuildingSystem.build_order(_port.id, building, place))


func _submit(order: Order) -> String:
	return _simulation.submit(FRENCH_ID, order)


func _site() -> Worksite:
	return _state.worksites_of(_port)[0]


func _on_the_road() -> Array[SiteCart]:
	return _state.site_carts_of(_port).filter(
		func(cart: SiteCart) -> bool: return cart.is_outside()
	)
