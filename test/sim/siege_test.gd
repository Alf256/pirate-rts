extends GdUnitTestSuite
## Attaque des bâtiments et prise des ports. Le joueur 1 est français, le 2 pirate et le
## 3 espagnol. Sans île, on marche partout sauf dans les ports et les bâtiments.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const SPANISH_ID: int = 3
const FRENCH_PORT: Vector2 = Vector2(0, 0)
## Hors de portée des canons du port, et de vue des autres.
const PLACE: Vector2 = Vector2(30, 0)

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _port: Port


func before_test() -> void:
	_balance = TestBalance.free_wood()
	_balance.port_cannon_arc = TAU  # Testé dans `port_defense_test.gd`.
	_balance.storm_count = 0
	for weapon: int in _balance.weapon_effects:
		_balance.weapon_effects[weapon] = {}  # Les armes sont testées à part.
	_balance.starting_wood = 0
	_balance.port_cannon_soldiers_hit = 0.0  # Testé à part.
	var map := SeaMap.open_sea()
	map.deposits.append(Deposit.create(Goods.GOLD, Vector2(0, 50)))
	map.deposits.append(Deposit.create(Goods.FOOD, Vector2(0, -50)))
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE, Faction.SPANISH],
		[Vector2(0, -300), Vector2(600, -300), Vector2(-600, -300)],
		1000, map, [FRENCH_PORT, Vector2(600, 0), Vector2(-600, 0)]
	), _balance)
	TestMaps.open_everything(_simulation)
	_state = _simulation._state
	_port = _state.ports_of(FRENCH_ID)[0]


func test_soldiers_damage_then_destroy_every_kind_of_building() -> void:
	var unit: Soldiers = _add(PIRATE_ID, PLACE + Vector2(15, 0))
	for building: int in Building.NAMES:
		_port.add_building(building, PLACE)
		assert_str(_attack(unit, PLACE)).is_empty()
		_simulation.advance(5.0)
		assert_float(_view(FRENCH_ID).ports[_port.id].damage_of(0)).is_greater(0.0)
		assert_bool(_port.has_building(building)).is_true()
		_simulation.advance(60.0)
		assert_bool(_port.has_building(building)).is_false()
		assert_int(_port.building_at(PLACE)).is_equal(-1)
		assert_int(unit.target_id).is_equal(0)


func test_a_destroyed_building_loses_its_effect_and_frees_its_place() -> void:
	_port.add_building(Building.TOWER, PLACE)
	_port.add_building(Building.DISTILLERY, Vector2(-30, 0))
	_port.refining[Goods.RUM] = 5.0
	assert_int(_port.cannons(_balance)).is_equal(1)
	_destroy(PLACE)
	_destroy(Vector2(-30, 0))
	assert_int(_port.cannons(_balance)).is_equal(0)
	assert_array(_port.products()).is_empty()
	assert_bool(_port.refining.has(Goods.RUM)).is_false()
	_port.stockpile = {Goods.WOOD: 9, Goods.STONE: 9, Goods.GOLD: 9}
	assert_str(_simulation.submit(
		FRENCH_ID, BuildingSystem.build_order(_port.id, Building.TOWER, PLACE)
	)).is_empty()


func test_a_better_building_lasts_longer() -> void:
	_port.add_building(Building.TOWER, PLACE)
	_port.building_levels[0] = 2
	BuildingRepairSystem.damage(_state, _port, PLACE, _balance.building_solidity(_port.owner_id, 1))
	assert_bool(_port.has_building(Building.TOWER)).is_true()
	BuildingRepairSystem.damage(_state, _port, PLACE, _balance.building_solidity_per_level)
	assert_bool(_port.has_building(Building.TOWER)).is_false()


func test_soldiers_spare_buildings_without_an_order() -> void:
	_port.add_building(Building.TOWER, PLACE)
	_add(PIRATE_ID, PLACE + Vector2(12, 0))
	_simulation.advance(10.0)
	assert_float(_port.building_damage[0]).is_equal(0.0)


func test_a_port_repairs_a_damaged_building_for_goods() -> void:
	var order: Order = BuildingRepairSystem.repair_order(_port.id, PLACE)
	_port.stockpile = {}
	_port.add_building(Building.TOWER, PLACE)
	assert_str(_simulation.submit(FRENCH_ID, order)).is_equal("Bâtiment intact")
	BuildingRepairSystem.damage(_state, _port, PLACE, 40.0)
	assert_dict(_balance.building_repair_price(40.0)).is_equal({Goods.WOOD: 2})
	assert_str(_simulation.submit(FRENCH_ID, order)).is_equal("Il manque 2 bois")
	assert_str(_simulation.submit(PIRATE_ID, order)).is_equal("Ce port n'est pas à vous")
	_port.stockpile = {Goods.WOOD: 3}
	assert_str(_simulation.submit(FRENCH_ID, order)).is_empty()
	assert_int(_port.stock_of(Goods.WOOD)).is_equal(1)
	assert_int(_view(FRENCH_ID).worksites_of(_port.id)[0].kind).is_equal(Worksite.Kind.REPAIR)
	assert_str(_simulation.submit(FRENCH_ID, order)).is_equal("Des travaux y sont déjà en cours")
	_simulation.advance(20.0)
	assert_float(_port.building_damage[0]).is_between(1.0, 39.0)
	TestMaps.finish_works(_simulation)
	assert_float(_port.building_damage[0]).is_equal(0.0)


## Sinon l'amélioration d'un bâtiment écroulé passerait au port. Ce qui n'était pas arrivé
## reste au port.
func test_work_on_a_destroyed_building_stops() -> void:
	_port.add_building(Building.TOWER, PLACE)
	var price: Dictionary[int, int] = _balance.upgrade_cost(Building.TOWER, 1)
	_port.stockpile = price.duplicate()
	assert_str(_simulation.submit(
		FRENCH_ID, UpgradeSystem.building_order(_port.id, PLACE)
	)).is_empty()
	_simulation.advance(1.0)
	assert_int(Cost.units(_port.stockpile)).is_equal(0)
	_destroy(PLACE)
	assert_dict(_state.worksites).is_empty()
	assert_int(Cost.units(_port.stockpile)).is_equal(Cost.units(price))
	_simulation.advance(30.0)
	assert_int(_port.level).is_equal(1)
	assert_int(Cost.units(_port.stockpile)).is_greater_equal(Cost.units(price))


func test_soldiers_beside_a_port_take_it_with_its_stock_and_buildings() -> void:
	_port.add_building(Building.DISTILLERY, PLACE)
	_port.add_building(Building.FUR_HOUSE, Vector2(-30, 0))
	_port.stockpile = {Goods.GOLD: 2, Goods.WOOD: 1}
	assert_array(_port.harvestable).contains([Goods.GOLD])
	_take_events()
	_add(PIRATE_ID, Vector2(0, 20))
	_simulation.advance(_balance.port_capture_time - 1.0)
	assert_int(_port.owner_id).is_equal(FRENCH_ID)
	_simulation.advance(1.5)
	for player_id: int in [FRENCH_ID, PIRATE_ID, SPANISH_ID]:
		var view: PlayerView = _view(player_id)
		assert_int(view.ports[_port.id].owner_id).is_equal(PIRATE_ID)
		assert_array(view.ports[_port.id].buildings).is_equal([Building.DISTILLERY, Building.FUR_HOUSE])
		assert_array(_types(player_id)).contains([PortCaptureSystem.CAPTURED])
	assert_int(_port.stock_of(Goods.GOLD)).is_equal(2)
	assert_array(_port.harvestable).is_equal([Goods.FOOD])
	var carts: Array[SiteCart] = _state.site_carts_of(_port)
	assert_array(carts).has_size(_port.max_site_carts(_balance))
	for cart: SiteCart in carts:
		assert_int(cart.owner_id).is_equal(PIRATE_ID)
	assert_str(_simulation.submit(
		FRENCH_ID, SoldiersSystem.recruit_order(_port.id)
	)).is_equal("Ce port n'est pas à vous")


func test_the_owner_is_warned_at_once_and_a_defender_stops_the_count() -> void:
	_take_events()
	var raiders: Soldiers = _add(PIRATE_ID, Vector2(0, 20))
	_simulation.advance(0.1)
	var alerts: Array = _simulation.take_events(FRENCH_ID).filter(
		func(event: MatchEvent) -> bool: return event.type == LandCombatSystem.ALERT
	)
	assert_int(alerts.size()).is_equal(1)
	assert_int((alerts[0] as MatchEvent).data["kind"]).is_equal(LandCombatSystem.Kind.PORT)
	_simulation.advance(10.0)
	var left: float = _view(FRENCH_ID).ports[_port.id].capture_time_left
	assert_float(left).is_between(18.0, 21.0)
	assert_float(_view(PIRATE_ID).ports[_port.id].capture_time_left).is_equal(left)
	# Un défenseur de l'autre côté du port : les murs arrêtent les tirs.
	var defender: Soldiers = _add(FRENCH_ID, Vector2(0, -20))
	_simulation.advance(40.0)
	assert_int(_port.owner_id).is_equal(FRENCH_ID)
	assert_float(_port.capture_time_left).is_equal(left)
	_state.soldiers.erase(raiders.id)
	_simulation.advance(0.1)
	assert_int(_port.capturer_id).is_equal(0)
	assert_int(defender.count).is_equal(_balance.soldiers_per_unit)


func test_a_capture_or_damage_never_betrays_hidden_soldiers() -> void:
	_port.add_building(Building.TOWER, PLACE)
	BuildingRepairSystem.damage(_state, _port, PLACE, 10.0)
	_add(PIRATE_ID, Vector2(0, 20))
	_simulation.advance(1.0)
	var seen: Port = _view(SPANISH_ID).ports[_port.id]
	assert_int(seen.capturer_id).is_equal(0)
	assert_float(seen.capture_time_left).is_equal(0.0)
	assert_float(seen.damage_of(0)).is_equal(0.0)
	assert_int(_view(PIRATE_ID).ports[_port.id].capturer_id).is_equal(PIRATE_ID)
	assert_float(_view(PIRATE_ID).ports[_port.id].damage_of(0)).is_equal(10.0)


func test_the_port_limit_still_applies() -> void:
	_state.add_port(PIRATE_ID, Vector2(600, 300))
	assert_int(_state.players[PIRATE_ID].max_ports).is_equal(2)
	_take_events()
	_add(PIRATE_ID, Vector2(0, 20))
	_simulation.advance(_balance.port_capture_time + 10.0)
	assert_int(_port.owner_id).is_equal(FRENCH_ID)
	assert_array(_types(PIRATE_ID).filter(
		func(type: StringName) -> bool: return type == PortCaptureSystem.REFUSED
	)).has_size(1)
	assert_array(_types(FRENCH_ID)).not_contains([LandCombatSystem.ALERT])
	# Un palier de plus, et la prise commence.
	_state.add_score(PIRATE_ID, 200)
	_simulation.advance(_balance.port_capture_time + 1.0)
	assert_int(_port.owner_id).is_equal(PIRATE_ID)
	assert_int(_state.ports_of(PIRATE_ID).size()).is_equal(3)


func test_a_lost_port_refunds_the_ship_it_was_building() -> void:
	var other: Port = _state.add_port(FRENCH_ID, Vector2(0, 400))
	_port.stockpile = {}
	other.stockpile = {}
	_port.build_time_left = 50.0
	_port.build_duration = 90.0
	_port.build_payment = {other.id: {Goods.WOOD: 3}}
	other.build_payment = {_port.id: {Goods.FOOD: 2}}
	_state.transfer_port(_port, PIRATE_ID)
	assert_bool(_port.is_building()).is_false()
	assert_int(other.stock_of(Goods.WOOD)).is_equal(3)
	assert_dict(other.build_payment).is_equal({other.id: {Goods.FOOD: 2}})


func test_port_guns_and_towers_shoot_soldiers() -> void:
	_balance.port_cannon_soldiers_hit = 1.0
	_port.level = _balance.port_gun_level
	var bare: Soldiers = _add(PIRATE_ID, Vector2(0, 45))
	_simulation.advance(0.1)
	assert_int(bare.count).is_equal(_balance.soldiers_per_unit - 1)
	assert_array(_types(PIRATE_ID)).contains([PortCannonSystem.FIRED, LandCombatSystem.ALERT])
	_port.add_building(Building.TOWER, PLACE)
	_simulation.advance(_balance.port_cannon_reload_time)
	assert_int(bare.count).is_equal(_balance.soldiers_per_unit - 3)
	_simulation.advance(10.0)
	assert_bool(_state.soldiers.has(bare.id)).is_false()
	assert_array(_types(PIRATE_ID)).contains([LandCombatSystem.LOST])


func test_the_guns_of_a_port_with_a_fort_fire_from_the_fort() -> void:
	_port.add_building(Building.FORT, -PLACE)
	_add(PIRATE_ID, Vector2(0, 45))
	_simulation.advance(0.1)
	var shots: Array[MatchEvent] = _simulation.take_events(FRENCH_ID).filter(
		func(event: MatchEvent) -> bool: return event.type == PortCannonSystem.FIRED
	)
	assert_int(shots.size()).is_equal(_port.cannons(_balance))
	for shot: MatchEvent in shots:
		assert_float((shot.data["from"] as Vector2).distance_to(-PLACE)).is_less(6.0)


## Le Fort est plus large qu'un autre bâtiment.
func test_blades_and_barrels_reach_the_walls_of_a_fort() -> void:
	_balance.weapon_effects = Balance.new().weapon_effects
	_port.add_building(Building.FORT, PLACE)
	for weapon: int in [SoldiersWeapon.SWORD, SoldiersWeapon.POWDER_BARREL]:
		var unit: Soldiers = _add(PIRATE_ID, Vector2.ZERO)
		unit.weapon = weapon
		unit.position = PLACE + Vector2(
			Balance.FORT_RADIUS + _balance.soldiers_range_of(unit) - 0.1, 0
		)
		var start: Vector2 = unit.position
		assert_str(_attack(unit, PLACE)).is_empty()
		_simulation.advance(0.1)
		assert_vector(unit.position).is_equal(start)
		if weapon == SoldiersWeapon.SWORD:
			assert_float(_port.damage_of(0)).is_greater(0.0)
		else:
			var barrel: PowderBarrel = _state.barrels.values()[0]
			assert_float(barrel.position.distance_to(PLACE)).is_equal_approx(Balance.FORT_RADIUS, 0.01)
		_state.soldiers.erase(unit.id)


func test_a_player_without_port_or_explorer_gets_a_rescue_ship() -> void:
	_take_events()
	for ship: Ship in _state.ships.values():
		ship.has_explorer = false
	_state.transfer_port(_port, PIRATE_ID)
	_simulation.advance(1.0)
	var ships: Array[Ship] = _view(FRENCH_ID).own_ships()
	assert_int(ships.size()).is_equal(2)
	assert_bool(ships[1].has_explorer).is_true()
	assert_bool(ships[1].is_protected).is_true()
	assert_array(_types(FRENCH_ID)).contains([RescueSystem.SENT])
	_simulation.advance(20.0)
	assert_int(_state.fleet_size(FRENCH_ID)).is_equal(2)
	# Il fonde un port, et la partie reprend.
	var site: PortSite = _state.add_port_site(ships[1].position + Vector2(-40, 0))
	assert_str(_simulation.submit(
		FRENCH_ID, FoundingSystem.found_order([ships[1].id], site.id)
	)).is_empty()
	_simulation.advance(_balance.port_founding_time + 20.0)
	assert_array(_state.ports_of(FRENCH_ID)).has_size(1)
	assert_bool(_state.ships[ships[1].id].is_protected).is_false()


func _add(player_id: int, place: Vector2) -> Soldiers:
	return _state.add_soldiers(player_id, place)


func _attack(unit: Soldiers, place: Vector2) -> String:
	return _simulation.submit(unit.owner_id, LandCombatSystem.attack_order(unit.id, place))


func _destroy(place: Vector2) -> void:
	BuildingRepairSystem.damage(_state, _port, place, 500.0)


func _take_events() -> void:
	for player_id: int in _state.players:
		_simulation.take_events(player_id)


func _types(player_id: int) -> Array:
	return _simulation.take_events(player_id).map(
		func(event: MatchEvent) -> StringName: return event.type
	)


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())
