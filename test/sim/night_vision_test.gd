extends GdUnitTestSuite
## La nuit, chacun voit moins loin. Le joueur 1 est français, le 2 pirate.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const FIELD: Vector2 = Vector2(900, 900)

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _pirate: Ship


func before_test() -> void:
	_balance = Balance.new()
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(0, 3000), Vector2(0, -3000)], 1000,
		SeaMap.open_sea(), [Vector2.ZERO, Vector2(3000, 0)]
	), _balance)
	_state = _simulation._state
	_pirate = _state.ships[_simulation.view_for(PIRATE_ID).own_ships()[0].id]


func test_ships_ports_and_soldiers_see_half_as_far_at_night() -> void:
	_state.add_ship(FRENCH_ID, FIELD)
	_state.add_soldiers(FRENCH_ID, -FIELD)
	for watcher: Array in [
		[FIELD, _balance.ship_vision], [Vector2.ZERO, _balance.port_vision],
		[-FIELD, _balance.soldiers_vision],
	]:
		var place: Vector2 = watcher[0]
		var reach: float = watcher[1]
		_state.time = 0.0
		assert_bool(_sees_pirate_at(place + Vector2(reach - 1.0, 0))).is_true()
		_state.time = _midnight()
		assert_bool(_sees_pirate_at(place + Vector2(reach - 1.0, 0))).is_false()
		assert_bool(_sees_pirate_at(place + Vector2(reach / 2.0 + 1.0, 0))).is_false()
		assert_bool(_sees_pirate_at(place + Vector2(reach / 2.0 - 1.0, 0))).is_true()
		_state.time = _day_length()
		assert_bool(_sees_pirate_at(place + Vector2(reach - 1.0, 0))).is_true()


func test_the_sight_shrinks_and_comes_back_little_by_little() -> void:
	var last: float = 1.0
	for step: int in 301:
		var share: float = DayCycle.vision_share(
			_balance, _balance.day_duration + _balance.twilight_duration * step / 300.0
		)
		assert_float(last - share).is_between(0.0, 0.002)
		last = share
	assert_float(last).is_equal(0.5)
	assert_float(DayCycle.vision_share(
		_balance, _day_length() - _balance.twilight_duration / 2.0
	)).is_equal_approx(0.75, 0.001)
	assert_float(DayCycle.time_to_day(_balance, _midnight())).is_equal_approx(
		_balance.night_duration / 2.0 + _balance.twilight_duration, 0.01
	)


func test_a_ship_hidden_by_the_night_is_never_sent() -> void:
	_state.add_ship(FRENCH_ID, FIELD)
	_pirate.position = FIELD + Vector2(97.25, 0)
	_state.time = _midnight()
	var trail := WakeTrail.new()
	trail.position = _pirate.position
	_state.wake_trails.append(trail)
	var sent: Dictionary = _simulation.view_for(FRENCH_ID).to_dict()
	assert_str(str(sent)).not_contains("97.25")
	assert_array(FogOfWar.seen_trails(_state, FRENCH_ID)).is_empty()
	_state.time = 0.0
	assert_int(FogOfWar.seen_trails(_state, FRENCH_ID).size()).is_equal(1)


func test_the_wreckers_light_shines_as_far_at_night() -> void:
	var port: Port = _state.ports_of(PIRATE_ID)[0]
	port.is_light_fed = true
	port.add_building(Building.WRECKERS_LIGHT, port.position + Vector2(0, 30))
	var reach: float = _balance.lighthouse_vision[0]
	var place: Vector2 = port.position + Vector2(0, 30.0 + reach - 1.0)
	for time: float in [0.0, _midnight()]:
		_state.time = time
		assert_bool(FogOfWar.sees(_state, PIRATE_ID, place)).is_true()


func test_soldiers_never_shoot_at_what_the_night_hides() -> void:
	_state.time = _midnight()
	var gunners: Soldiers = _state.add_soldiers(FRENCH_ID, FIELD, SoldiersWeapon.CANNON)
	var reach: float = _balance.soldiers_range_of(gunners)
	assert_float(reach).is_greater(_balance.soldiers_vision * _balance.night_vision)
	var target: Soldiers = _state.add_soldiers(PIRATE_ID, FIELD + Vector2(reach - 2.0, 0))
	_simulation.advance(10.0)
	assert_int(target.count).is_equal(_balance.soldiers_per_unit)
	_state.time = 0.0
	_simulation.advance(10.0)
	assert_int(target.count).is_less(_balance.soldiers_per_unit)


## Tout ce qui tire ou aborde seul reste à portée de vue : personne n'est touché par un
## ennemi qui ne le voit pas.
func test_ships_and_ports_shoot_and_board_within_their_night_sight() -> void:
	var share: float = _balance.night_vision
	var long_guns: float = _balance.module_effects[ShipModule.LONG_GUNS][&"gun_reach"]
	assert_float(_balance.gun_stats[GunType.SHORT].reach * long_guns).is_less(_balance.ship_vision * share)
	assert_float(_balance.boarding_range).is_less(_balance.ship_vision * share)
	assert_float(_balance.harpoon_range).is_less(_balance.ship_vision * share)
	assert_float(_balance.port_cannon_range).is_less(_balance.port_vision * share)


func test_a_pursuit_ends_when_the_night_hides_the_target() -> void:
	var hunter: Ship = _state.add_ship(FRENCH_ID, FIELD)
	_pirate.position = FIELD + Vector2(100, 0)
	assert_str(_simulation.submit(
		FRENCH_ID, AttackSystem.attack_order([hunter.id], _pirate.id)
	)).is_empty()
	_simulation.advance(0.1)
	assert_int(hunter.attack_target_id).is_equal(_pirate.id)
	_state.time = _midnight()
	_simulation.advance(0.1)
	assert_int(hunter.attack_target_id).is_equal(0)
	assert_bool(hunter.has_destination).is_true()


func _sees_pirate_at(place: Vector2) -> bool:
	_pirate.position = place
	return _simulation.view_for(FRENCH_ID).ships.has(_pirate.id)


func _midnight() -> float:
	return _balance.day_duration + _balance.twilight_duration + _balance.night_duration / 2.0


func _day_length() -> float:
	return _balance.day_duration + _balance.night_duration + 2.0 * _balance.twilight_duration
