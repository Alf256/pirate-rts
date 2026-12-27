extends GdUnitTestSuite
## Niveaux et améliorations des navires : celles du baleinier, puis celles du combat. Le joueur 1 est français, le 2 pirate.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const PLACE := Vector2(600, 0)

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _whaler: Ship


func before_test() -> void:
	_balance = TestBalance.sure_boarding(Balance.new())
	_balance.shots_per_gun = 1000000  # Les munitions sont testées dans magazine_test.
	_balance.shot_damage = 0.0
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(40, 0), Vector2(0, 1960)], 1000,
		SeaMap.open_sea(), [Vector2.ZERO, Vector2(0, 2000)]
	), _balance)
	_state = _simulation._state
	_whaler = _state.add_ship(FRENCH_ID, PLACE, 0.0, ShipClass.WHALER)


func test_a_whaler_reaches_level_seven_and_the_others_stay_at_three() -> void:
	var frigate: Ship = _state.add_ship(FRENCH_ID, PLACE, 0.0, ShipClass.FRIGATE)
	for expected: Array in [[1, 1, 1], [2, 2, 2], [5, 3, 3], [9, 4, 3], [14, 5, 3], [20, 6, 3], [27, 7, 3], [90, 7, 3]]:
		for ship: Ship in [_whaler, frigate]:
			ship.experience = 0
			ship.gain_experience(_balance, expected[0] as int)
		assert_int(_whaler.level).is_equal(expected[1])
		assert_int(frigate.level).is_equal(expected[2])


func test_each_level_gives_one_choice() -> void:
	assert_str(_choose(ShipUpgrade.HOLD)).contains("un niveau de plus")
	_whaler.gain_experience(_balance, 5)
	assert_str(_choose(ShipUpgrade.HOLD)).is_empty()
	assert_str(_choose(ShipUpgrade.HARPOON)).is_empty()
	assert_str(_choose(ShipUpgrade.HOLD)).contains("un niveau de plus")
	assert_array(_view(PIRATE_ID).ships.keys()).not_contains([_whaler.id])
	assert_array(_view(FRENCH_ID).ships[_whaler.id].upgrades).is_equal(
		[ShipUpgrade.HOLD, ShipUpgrade.HARPOON]
	)
	var frigate: Ship = _state.add_ship(FRENCH_ID, PLACE, 0.0, ShipClass.FRIGATE)
	frigate.gain_experience(_balance, 5)
	assert_str(_simulation.submit(
		FRENCH_ID, ShipUpgradeSystem.choose_order(frigate.id, ShipUpgrade.HOLD)
	)).contains("Seul un baleinier")


func test_the_same_upgrade_adds_up() -> void:
	var speed: float = _balance.factor_of(_whaler, &"speed")
	var whale := Whale.new()
	whale.position = PLACE + Vector2(19, 0)
	_whaler.upgrades = [ShipUpgrade.HOLD, ShipUpgrade.HOLD]
	assert_int(_balance.holds_of(_whaler)).is_equal(6)
	_whaler.upgrades = [ShipUpgrade.WINDWARD, ShipUpgrade.WINDWARD]
	assert_float(_balance.factor_of(_whaler, &"speed")).is_equal_approx(speed * 1.2, 0.001)
	assert_int(_balance.holds_of(_whaler)).is_equal(4)
	_whaler.upgrades = [ShipUpgrade.HARPOON, ShipUpgrade.HARPOON]
	assert_float(_balance.harpoon_chance(_whaler, whale)).is_equal_approx(0.7, 0.001)


func test_beyond_level_three_only_upgrades_give_speed() -> void:
	_whaler.level = 3
	var speed: float = _balance.level_speed_of(_whaler)
	assert_float(speed).is_equal_approx(0.2, 0.001)
	_whaler.level = 7
	assert_float(_balance.level_speed_of(_whaler)).is_equal(speed)


## Un petit navire qui a beaucoup d'expérience ne perd rien en devenant baleinier.
func test_a_small_ship_brings_its_experience() -> void:
	var port: Port = _state.ports_of(FRENCH_ID)[0]
	for goods: int in _balance.class_cost:
		port.stockpile[goods] = 9
	var ship: Ship = _state.add_ship(
		FRENCH_ID, port.position + Vector2(15, 0), 0.0, ShipClass.SMALL
	)
	ship.gain_experience(_balance, 10)
	assert_int(ship.level).is_equal(3)
	assert_str(_simulation.submit(
		FRENCH_ID, ShipClassSystem.choose_order(ship.id, ShipClass.WHALER)
	)).is_empty()
	assert_int(ship.level).is_equal(4)
	assert_int(ShipUpgrade.open_count(ship)).is_equal(3)


func test_a_captured_whaler_keeps_its_upgrades() -> void:
	_whaler.gain_experience(_balance, 5)
	_choose(ShipUpgrade.WINDWARD)
	var pirate: Ship = _state.add_ship(PIRATE_ID, PLACE + Vector2(0, 5))
	_whaler.hull = 10.0
	_simulation.submit(PIRATE_ID, BoardingSystem.board_order([pirate.id], _whaler.id))
	for _step: int in 300:
		_simulation.advance(0.1)
		if _whaler.owner_id == PIRATE_ID:
			break
	assert_int(_whaler.owner_id).is_equal(PIRATE_ID)
	assert_array(_view(PIRATE_ID).ships[_whaler.id].upgrades).is_equal([ShipUpgrade.WINDWARD])
	assert_str(_simulation.submit(
		PIRATE_ID, ShipUpgradeSystem.choose_order(_whaler.id, ShipUpgrade.HOLD)
	)).is_empty()


# Combat

func test_the_other_ships_choose_combat_upgrades() -> void:
	for ship_class: int in [
		ShipClass.NONE, ShipClass.SMALL, ShipClass.FRIGATE, ShipClass.GALLEON,
		ShipClass.SHIP_OF_THE_LINE,
	]:
		var ship: Ship = _state.add_ship(FRENCH_ID, PLACE, 0.0, ship_class)
		assert_str(_choose_for(ship, ShipUpgrade.RAPID_FIRE)).contains("un niveau de plus")
		ship.gain_experience(_balance, 5)
		assert_str(_choose_for(ship, ShipUpgrade.HARPOON)).contains("Seul un baleinier")
		assert_str(_choose_for(ship, ShipUpgrade.RAPID_FIRE)).is_empty()
		assert_str(_choose_for(ship, ShipUpgrade.RAPID_FIRE)).is_empty()
		assert_str(_choose_for(ship, ShipUpgrade.BALLISTICS)).contains("un niveau de plus")
		assert_array(_view(FRENCH_ID).ships[ship.id].upgrades).is_equal(
			[ShipUpgrade.RAPID_FIRE, ShipUpgrade.RAPID_FIRE]
		)
	_whaler.gain_experience(_balance, 5)
	assert_str(_choose(ShipUpgrade.BALLISTICS)).contains("ses propres améliorations")


## Mesuré en tirant : le délai entre deux bordées du même flanc.
func test_rapid_fire_really_shoots_more_often() -> void:
	var waits: Array[float] = []
	for count: int in 3:
		var shooter: Ship = _duel(20.0)
		for _index: int in count:
			shooter.upgrades.append(ShipUpgrade.RAPID_FIRE)
		_simulation.advance(Simulation.STEP)
		waits.append(maxf(shooter.larboard_reload, shooter.starboard_reload))
	assert_float(waits[0]).is_greater(0.0)
	assert_float(waits[1] / waits[0]).is_equal_approx(0.85, 0.001)
	assert_float(waits[2] / waits[0]).is_equal_approx(0.85 * 0.85, 0.001)


## Mesuré en tirant : la part des boulets qui touchent, de près puis de loin.
func test_powder_and_ballistics_really_hit_more(
	upgrade: int, near: float, far: float, _test_parameters := [
		[ShipUpgrade.RAPID_FIRE, 0.5, 0.1667],
		[ShipUpgrade.GENEROUS_POWDER, 0.7, 0.1667],
		[ShipUpgrade.BALLISTICS, 0.5, 0.3667],
	]
) -> void:
	_balance.gun_reload_time = Simulation.STEP
	_state.dice.seed = 3
	for case: Array in [[20.0, near], [30.0, far]]:
		var shooter: Ship = _duel(case[0])
		shooter.upgrades = [upgrade, upgrade]
		assert_float(
			_balance.broadside_chance(_view(FRENCH_ID).ships[shooter.id], case[0])
		).is_equal_approx(case[1], 0.001)
		_simulation.take_events(FRENCH_ID)
		_simulation.advance(20.0)
		var hits: int = 0
		var balls: int = 0
		for event: MatchEvent in _simulation.take_events(FRENCH_ID):
			if event.type == BroadsideSystem.LANDED:
				hits += (event.data["hits"] as PackedByteArray).count(1)
				balls += (event.data["hits"] as PackedByteArray).size()
		assert_int(balls).is_greater(1500)
		assert_float(hits / float(balls)).is_equal_approx(case[1], 0.04)


func test_a_ball_never_goes_beyond_the_reach() -> void:
	_whaler.upgrades = [ShipUpgrade.BALLISTICS]
	assert_float(_balance.hit_chance(
		_whaler, GunType.SHORT, _balance.gun_stats[GunType.SHORT].reach + 1.0
	)).is_equal(0.0)


func test_a_captured_ship_keeps_its_combat_upgrades() -> void:
	var prize: Ship = _state.add_ship(FRENCH_ID, PLACE, 0.0, ShipClass.FRIGATE)
	prize.gain_experience(_balance, 5)
	_choose_for(prize, ShipUpgrade.BALLISTICS)
	prize.hull = 10.0
	var pirate: Ship = _state.add_ship(PIRATE_ID, PLACE + Vector2(0, 5))
	_simulation.submit(PIRATE_ID, BoardingSystem.board_order([pirate.id], prize.id))
	for _step: int in 300:
		_simulation.advance(0.1)
		if prize.owner_id == PIRATE_ID:
			break
	assert_int(prize.owner_id).is_equal(PIRATE_ID)
	assert_array(_view(PIRATE_ID).ships[prize.id].upgrades).is_equal([ShipUpgrade.BALLISTICS])


## Un petit navire devenu baleinier garde ce qu'il a déjà choisi, sans choix de plus.
func test_a_whaler_keeps_the_upgrades_of_the_small_ship() -> void:
	_whaler.level = 3
	_whaler.upgrades = [ShipUpgrade.RAPID_FIRE]
	assert_int(ShipUpgrade.open_count(_whaler)).is_equal(1)
	assert_str(_choose(ShipUpgrade.HOLD)).is_empty()
	assert_array(_whaler.upgrades).is_equal([ShipUpgrade.RAPID_FIRE, ShipUpgrade.HOLD])


## Un tireur français et une cible pirate qui ne répond pas, seuls à cet endroit.
func _duel(distance: float) -> Ship:
	for ship: Ship in _state.ships.values():
		_state.ships.erase(ship.id)
	var shooter: Ship = _state.add_ship(FRENCH_ID, PLACE)
	var target: Ship = _state.add_ship(PIRATE_ID, PLACE + Vector2(0, distance))
	target.larboard_reload = 1000.0
	target.starboard_reload = 1000.0
	return shooter


func _choose_for(ship: Ship, upgrade: int) -> String:
	return _simulation.submit(FRENCH_ID, ShipUpgradeSystem.choose_order(ship.id, upgrade))


func _choose(upgrade: int) -> String:
	return _simulation.submit(
		FRENCH_ID, ShipUpgradeSystem.choose_order(_whaler.id, upgrade)
	)


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())
