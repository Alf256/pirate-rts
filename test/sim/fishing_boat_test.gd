extends GdUnitTestSuite
## Barque de pêche : la cabane l'arme au niveau 3, son joueur la mène à un banc et lance le filet.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const HUT: Vector2 = Vector2(0, 30)

var _balance: Balance
var _simulation: Simulation
var _state: Match


func before_test() -> void:
	_balance = TestBalance.endless_day()
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(0, -160), Vector2(900, -160)],
		_balance.target_score, SeaMap.open_sea(), [Vector2.ZERO, Vector2(900, 0)]
	), _balance)
	_state = _simulation._state
	_port().add_building(Building.FISHING_HUT, HUT)
	_port().stockpile.clear()


func test_there_is_no_boat_below_the_third_level() -> void:
	for level: int in [1, 2]:
		_port().building_levels[0] = level
		_simulation.advance(1.0)
		assert_object(_boat()).is_null()
	_port().building_levels[0] = 3
	_simulation.advance(1.0)
	assert_object(_boat()).is_not_null()
	assert_int(_boat().owner_id).is_equal(FRENCH_ID)
	var boats: Array = _state.ships.values().filter(
		func(ship: Ship) -> bool: return ship.is_fishing_boat()
	)
	assert_int(boats.size()).is_equal(1)


func test_it_takes_no_place_in_the_fleet_and_carries_no_gun() -> void:
	var before: int = _state.fleet_size(FRENCH_ID)
	_arm()
	assert_int(_state.fleet_size(FRENCH_ID)).is_equal(before)
	assert_int(_view(FRENCH_ID).fleet_size()).is_equal(before)
	assert_int(_boat().gun_count()).is_equal(0)
	_state.ships[_enemy().id].position = _boat().position + Vector2(20, 0)
	assert_str(_simulation.submit(
		FRENCH_ID, BoardingSystem.board_order([_boat().id], _enemy().id)
	)).contains("barque de pêche")
	assert_array(ShipModule.open_choices(_boat(), Faction.FRENCH)).is_empty()
	assert_str(_simulation.submit(
		FRENCH_ID, ModuleSystem.install_order(_boat().id, ShipModule.LARGE_HOLD)
	)).contains("ne peut pas recevoir")


func test_it_moves_like_a_ship() -> void:
	_arm()
	var place: Vector2 = _boat().position + Vector2(0, 80)
	assert_str(_simulation.submit(
		FRENCH_ID, MovementSystem.move_order([_boat().id], place)
	)).is_empty()
	_simulation.advance(20.0)
	assert_float(_boat().position.distance_to(place)).is_less(12.0)


func test_a_good_cast_feeds_its_colony_then_the_shoal_dives() -> void:
	_balance.net_chance = 1.0
	_arm()
	var shoal: FishShoal = _follow_a_shoal()
	assert_bool(_balance.is_good_net_distance(_boat(), shoal)).is_true()
	assert_str(_cast()).is_empty()
	_simulation.advance(1.0)
	assert_float(_view(FRENCH_ID).ships[_boat().id].net_progress).is_greater(0.0)
	assert_str(_cast()).is_equal("Le filet est déjà à l'eau")
	_simulation.advance(_balance.net_time)
	assert_int(_port().stock_of(Goods.FOOD)).is_equal(_balance.net_food)
	assert_bool(shoal.is_under).is_true()
	assert_str(_cast()).contains("au fond")
	assert_int(_events(FRENCH_ID, FishingSystem.CAUGHT)).is_equal(1)
	assert_int(_events(PIRATE_ID, FishingSystem.CAUGHT)).is_equal(0)


func test_a_cast_from_afar_has_less_chance() -> void:
	_arm()
	var shoal: FishShoal = _follow_a_shoal()
	var good: float = _balance.net_chance_from(_boat(), shoal)
	_boat().position = shoal.position + Vector2(_balance.net_good_max + 3.0, 0)
	assert_float(_balance.net_chance_from(_boat(), shoal)).is_less(good)
	_boat().position = shoal.position + Vector2(_balance.net_range + 9.0, 0)
	assert_str(_cast()).contains("Trop loin")


func test_a_new_order_brings_the_net_back_empty() -> void:
	_balance.net_chance = 1.0
	_arm()
	_follow_a_shoal()
	_cast()
	_simulation.submit(FRENCH_ID, MovementSystem.move_order([_boat().id], Vector2(200, 200)))
	_simulation.advance(_balance.net_time * 2.0)
	assert_int(_port().stock_of(Goods.FOOD)).is_equal(0)


func test_the_hut_keeps_working_while_the_boat_fishes() -> void:
	_balance.net_chance = 1.0
	_arm()
	_follow_a_shoal()
	_cast()
	_simulation.advance(_balance.harvest_time)
	assert_int(_port().stock_of(Goods.FOOD)).is_greater(_balance.net_food)


func test_once_sunk_it_is_rebuilt_for_one_wood() -> void:
	_arm()
	assert_str(_rebuild()).contains("déjà sa barque")
	var lost: int = _boat().id
	_boat().hull = 0.0
	_simulation.advance(5.0)
	assert_object(_boat()).is_null()
	_port().add_building(Building.SAWMILL, Vector2(-30, 0))
	_simulation.advance(1.0)
	assert_str(_rebuild()).is_not_empty()
	_port().stockpile[Goods.WOOD] = 1
	assert_str(_rebuild()).is_empty()
	assert_int(_port().stock_of(Goods.WOOD)).is_equal(0)
	assert_object(_boat()).is_not_null()
	assert_int(_boat().id).is_not_equal(lost)


func test_it_disappears_with_its_hut_and_a_captor_gets_his_own() -> void:
	_arm()
	_state.transfer_port(_port(), PIRATE_ID)
	_simulation.advance(1.0)
	assert_int(_boat().owner_id).is_equal(PIRATE_ID)
	BuildingRepairSystem.damage(_state, _port(), HUT, 9999.0)
	_simulation.advance(1.0)
	assert_object(_boat()).is_null()
	assert_bool(_state.ships.values().any(
		func(ship: Ship) -> bool: return ship.is_fishing_boat()
	)).is_false()


func test_shoals_are_only_known_in_sight() -> void:
	var near: FishShoal = FishingSystem.add_shoal(_state, Vector2(30, 40))
	var far: FishShoal = FishingSystem.add_shoal(_state, Vector2(450, 3000))
	assert_int(_view(FRENCH_ID).shoals.size()).is_equal(1)
	assert_int(_view(PIRATE_ID).shoals.size()).is_equal(0)
	_arm()
	assert_str(_simulation.submit(
		FRENCH_ID, FishingSystem.fish_order([_boat().id], far.id)
	)).contains("en vue")
	assert_str(_simulation.submit(
		FRENCH_ID, FishingSystem.fish_order([_flagship().id], near.id)
	)).contains("Seule une barque")


func test_every_port_of_the_map_has_a_shoal_nearby() -> void:
	var map: SeaMap = CaribbeanMap.create()
	var places: PackedVector2Array = FishShoal.places_of(_balance, map)
	assert_int(places.size()).is_greater_equal(map.all_ports().size())
	for port: Vector2 in map.all_ports():
		assert_bool(Array(places).any(func(place: Vector2) -> bool:
			return place.distance_to(port) <= _balance.shoal_port_reach
		)).override_failure_message("Pas de banc près du port %s" % port).is_true()


func _arm() -> void:
	_port().building_levels[0] = 3
	_simulation.advance(1.0)


## La barque arrive à bonne distance d'un banc resté en surface.
func _follow_a_shoal() -> FishShoal:
	var shoal: FishShoal = FishingSystem.add_shoal(_state, HUT + Vector2(60, 0))
	shoal.phase_left = 9999.0
	assert_str(_simulation.submit(
		FRENCH_ID, FishingSystem.fish_order([_boat().id], shoal.id)
	)).is_empty()
	for _step: int in 60:
		if not _balance.is_good_net_distance(_boat(), shoal):
			_simulation.advance(0.5)
	return shoal


func _cast() -> String:
	return _simulation.submit(FRENCH_ID, FishingSystem.cast_order([_boat().id]))


func _rebuild() -> String:
	return _simulation.submit(FRENCH_ID, FishingSystem.rebuild_order(_port().id))


func _events(player_id: int, type: StringName) -> int:
	return _simulation.take_events(player_id).filter(
		func(event: MatchEvent) -> bool: return event.type == type
	).size()


func _boat() -> Ship:
	return _state.ships.get(_port().boat_id)


func _flagship() -> Ship:
	return _view(FRENCH_ID).own_ships()[0]


func _enemy() -> Ship:
	return _view(PIRATE_ID).own_ships()[0]


func _port() -> Port:
	return _state.ports.values()[0]


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())
