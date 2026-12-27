extends GdUnitTestSuite
## Niveaux et améliorations du baleinier. Le joueur 1 est français, le 2 pirate.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const PLACE := Vector2(600, 0)

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _whaler: Ship


func before_test() -> void:
	_balance = TestBalance.sure_boarding(Balance.new())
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
	assert_str(_choose(WhalerUpgrade.HOLD)).contains("un niveau de plus")
	_whaler.gain_experience(_balance, 5)
	assert_str(_choose(WhalerUpgrade.HOLD)).is_empty()
	assert_str(_choose(WhalerUpgrade.HARPOON)).is_empty()
	assert_str(_choose(WhalerUpgrade.HOLD)).contains("un niveau de plus")
	assert_array(_view(PIRATE_ID).ships.keys()).not_contains([_whaler.id])
	assert_array(_view(FRENCH_ID).ships[_whaler.id].upgrades).is_equal(
		[WhalerUpgrade.HOLD, WhalerUpgrade.HARPOON]
	)
	var frigate: Ship = _state.add_ship(FRENCH_ID, PLACE, 0.0, ShipClass.FRIGATE)
	frigate.gain_experience(_balance, 5)
	assert_str(_simulation.submit(
		FRENCH_ID, WhalerUpgradeSystem.choose_order(frigate.id, WhalerUpgrade.HOLD)
	)).contains("Seul un baleinier")


func test_the_same_upgrade_adds_up() -> void:
	var speed: float = _balance.factor_of(_whaler, &"speed")
	var whale := Whale.new()
	whale.position = PLACE + Vector2(19, 0)
	_whaler.upgrades = [WhalerUpgrade.HOLD, WhalerUpgrade.HOLD]
	assert_int(_balance.holds_of(_whaler)).is_equal(6)
	_whaler.upgrades = [WhalerUpgrade.WINDWARD, WhalerUpgrade.WINDWARD]
	assert_float(_balance.factor_of(_whaler, &"speed")).is_equal_approx(speed * 1.2, 0.001)
	assert_int(_balance.holds_of(_whaler)).is_equal(4)
	_whaler.upgrades = [WhalerUpgrade.HARPOON, WhalerUpgrade.HARPOON]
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
	assert_int(WhalerUpgrade.open_count(ship)).is_equal(3)


func test_a_captured_whaler_keeps_its_upgrades() -> void:
	_whaler.gain_experience(_balance, 5)
	_choose(WhalerUpgrade.WINDWARD)
	var pirate: Ship = _state.add_ship(PIRATE_ID, PLACE + Vector2(0, 5))
	_whaler.hull = 10.0
	_simulation.submit(PIRATE_ID, BoardingSystem.board_order([pirate.id], _whaler.id))
	for _step: int in 300:
		_simulation.advance(0.1)
		if _whaler.owner_id == PIRATE_ID:
			break
	assert_int(_whaler.owner_id).is_equal(PIRATE_ID)
	assert_array(_view(PIRATE_ID).ships[_whaler.id].upgrades).is_equal([WhalerUpgrade.WINDWARD])
	assert_str(_simulation.submit(
		PIRATE_ID, WhalerUpgradeSystem.choose_order(_whaler.id, WhalerUpgrade.HOLD)
	)).is_empty()


func _choose(upgrade: int) -> String:
	return _simulation.submit(
		FRENCH_ID, WhalerUpgradeSystem.choose_order(_whaler.id, upgrade)
	)


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())
