extends GdUnitTestSuite
## Jeter et lever l'ancre, près d'une île ronde au centre de la mer.

const PLAYER_ID: int = 1
const FOE_ID: int = 2
const NEAR_COAST := Vector2(-100, 0)
const GOAL := Vector2(-300, 0)

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _ship: Ship


func before_test() -> void:
	_balance = Balance.new()
	var map: SeaMap = SeaMap.open_sea()
	var island: PackedVector2Array = []
	for corner: int in 24:
		island.append(Vector2.from_angle(TAU * corner / 24.0) * 60.0)
	map.islands = [island]
	_simulation = TestFleet.without_flagships(Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [NEAR_COAST, Vector2(800, 700)], 1000, map,
		[Vector2(-800, 700), Vector2(900, 700)]
	), _balance))
	_state = _simulation._state
	_ship = _state.ships[1]
	_ship.position = NEAR_COAST
	_ship.heading = PI


func test_it_drops_only_near_a_coast() -> void:
	_ship.position = Vector2(-60.0 - _balance.anchor_range - 5.0, 0)
	assert_str(_drop()).contains("Trop loin d'une côte")
	_simulation.advance(1.0)
	assert_float(_ship.anchor).is_equal(0.0)
	_ship.position.x += 10.0
	assert_str(_drop()).is_empty()
	assert_str(_drop()).contains("déjà à l'ancre")
	_simulation.advance(_balance.anchor_drop_time + 0.1)
	assert_float(_ship.anchor).is_equal(1.0)


func test_it_never_drops_by_itself() -> void:
	_simulation.advance(60.0)
	assert_float(_ship.anchor).is_equal(0.0)


func test_dropping_stops_a_moving_ship() -> void:
	_simulation.submit(PLAYER_ID, MovementSystem.move_order([1], GOAL))
	_simulation.advance(0.5)
	assert_str(_drop()).is_empty()
	var place: Vector2 = _ship.position
	_simulation.advance(20.0)
	assert_vector(_ship.position).is_equal(place)


## Il attend de lever l'ancre, puis part sans autre ordre.
func test_an_order_weighs_it_then_the_ship_leaves() -> void:
	_drop()
	_simulation.advance(5.0)
	assert_str(_simulation.submit(PLAYER_ID, MovementSystem.move_order([1], GOAL))).is_empty()
	_simulation.advance(_balance.anchor_weigh_time - 0.2)
	assert_vector(_ship.position).is_equal(NEAR_COAST)
	assert_float(_ship.anchor).is_between(0.0, 0.1)
	_simulation.advance(5.0)
	assert_float(_ship.position.x).is_less(NEAR_COAST.x - 20.0)


func test_attacking_a_far_ship_weighs_it_too() -> void:
	var foe: Ship = _state.ships[2]
	foe.position = NEAR_COAST + Vector2(-90, 0)
	_drop()
	_simulation.advance(4.0)
	assert_str(_simulation.submit(PLAYER_ID, AttackSystem.attack_order([1], 2))).is_empty()
	_simulation.advance(1.0)
	assert_bool(_ship.is_anchoring).is_false()


func test_its_guns_hit_better_only_once_it_holds() -> void:
	var gun: int = _ship.guns.keys()[0]
	var usual: float = _balance.hit_chance(_ship, gun, 20.0)
	_drop()
	_simulation.advance(_balance.anchor_drop_time - 0.5)
	assert_float(_balance.hit_chance(_ship, gun, 20.0)).is_equal(usual)
	_simulation.advance(1.0)
	assert_float(_balance.hit_chance(_ship, gun, 20.0)).is_equal_approx(
		usual + _balance.anchor_hit_chance, 0.0001
	)
	assert_float(_balance.hit_chance(_ship, gun, 500.0)).is_equal(0.0)
	assert_str(_simulation.submit(PLAYER_ID, AnchorSystem.weigh_order([1]))).is_empty()
	_simulation.advance(0.1)
	assert_float(_balance.hit_chance(_ship, gun, 20.0)).is_equal(usual)


func test_it_still_fires_at_anchor() -> void:
	_drop()
	_simulation.advance(4.0)
	_state.ships[2].position = NEAR_COAST + Vector2(0, 20)
	_simulation.advance(0.2)
	assert_float(maxf(_ship.larboard_reload, _ship.starboard_reload)).is_greater(0.0)
	assert_float(_ship.anchor).is_equal(1.0)


## Les voiles repliées le montrent à tous.
func test_a_foe_sees_it() -> void:
	_state.ships[2].position = NEAR_COAST + Vector2(0, 90)
	_drop()
	_simulation.advance(4.0)
	var seen: Ship = PlayerView.from_dict(_simulation.view_for(FOE_ID).to_dict()).ships[1]
	assert_float(seen.anchor).is_equal(1.0)


## Trop loin de la côte pour être au mouillage, un petit navire vide dériverait.
func test_it_holds_a_ship_that_would_drift() -> void:
	_state.map.has_weather = true
	_ship.ship_class = ShipClass.SMALL
	_ship.guns.clear()
	_drop()
	_simulation.advance(20.0)
	assert_float(_ship.position.distance_to(NEAR_COAST)).is_less(0.7)
	assert_float(_ship.anchor).is_equal(1.0)


func test_a_raft_has_no_anchor() -> void:
	_drop()
	_simulation.advance(4.0)
	_ship.is_raft = true
	_simulation.advance(0.1)
	assert_float(_ship.anchor).is_equal(0.0)
	assert_str(_drop()).contains("radeau")


func test_a_fishing_boat_has_no_anchor() -> void:
	_ship.ship_class = ShipClass.FISHING_BOAT
	assert_str(_drop()).contains("barque")


func _drop() -> String:
	return _simulation.submit(PLAYER_ID, AnchorSystem.drop_order([1]))
