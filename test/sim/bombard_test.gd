extends GdUnitTestSuite
## Un navire pilonne la terre. Le joueur 1 est français, le 2 pirate.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const LAND: PackedVector2Array = [
	Vector2(-200, -200), Vector2(200, -200), Vector2(200, 200), Vector2(-200, 200),
]
const TARGET := Vector2(-185, 120)

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _ship: Ship


func before_test() -> void:
	_balance = Balance.new()
	_balance.storm_count = 0
	var map := SeaMap.new()
	map.bounds = Rect2(-400, -400, 800, 800)
	map.islands = [LAND]
	_simulation = TestFleet.without_flagships(Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(-350, 0), Vector2(350, 0)],
		1000, map, [Vector2(-200, 0), Vector2(200, 0)]
	), _balance))
	_state = _simulation._state
	_ship = _state.add_ship(FRENCH_ID, Vector2(-240, 120), PI / 2.0, ShipClass.FRIGATE)
	_ship.guns = {GunType.GREAT_CULVERIN: 10}
	_ship.shots = {Ammo.ROUND_SHOT: 500}
	_ship.powder = 500


func test_a_ship_shapes_the_shore_and_mows_down_soldiers() -> void:
	var foe: Soldiers = _state.add_soldiers(PIRATE_ID, TARGET)
	foe.reload = 1000.0
	assert_str(_bombard(TARGET)).is_empty()
	_simulation.advance(20.0)
	assert_int(_ship.powder).is_less(500)
	assert_int(_state.ground.size()).is_greater(0)
	assert_bool(not _state.soldiers.has(foe.id) or foe.count < _balance.soldiers_per_unit).is_true()


func test_it_comes_within_reach_first() -> void:
	_ship.position = Vector2(-380, 120)
	assert_str(_bombard(TARGET)).is_empty()
	assert_bool(_ship.has_destination).is_true()
	_simulation.advance(60.0)
	assert_bool(_ship.has_destination).is_false()
	assert_float(_ship.position.distance_to(TARGET)).is_less(_balance.gun_reach_of(_ship))
	assert_int(_state.ground.size()).is_greater(0)


func test_another_order_or_cease_fire_stops_it() -> void:
	_ship.fire_stance = FireStance.HOLD
	_bombard(TARGET)
	_simulation.advance(5.0)
	assert_int(_ship.powder).is_equal(500)
	_simulation.submit(FRENCH_ID, MovementSystem.move_order([_ship.id], Vector2(-300, 0)))
	assert_bool(_ship.is_bombarding).is_false()


func test_what_it_refuses() -> void:
	assert_str(_bombard(Vector2(-300, 120))).is_equal("Visez un point à terre")
	assert_str(_bombard(Vector2(0, 0))).is_equal("Trop loin dans les terres pour ces canons")
	_ship.guns = {}
	assert_str(_bombard(TARGET)).is_equal("Sans canon, impossible d'attaquer")


## Celui qui ne voit que le point visé ne sait pas d'où vient le tir.
func test_a_hidden_ship_stays_hidden() -> void:
	_state.add_soldiers(PIRATE_ID, TARGET + Vector2(14, 0)).reload = 1000.0
	_balance.soldiers_vision = 25.0
	_bombard(TARGET)
	_simulation.advance(8.0)
	var struck: Array[MatchEvent] = _simulation.take_events(PIRATE_ID).filter(
		func(event: MatchEvent) -> bool: return event.type == GroundSystem.STRUCK
	)
	assert_array(struck).is_not_empty()
	for event: MatchEvent in struck:
		assert_bool(event.data.has("from")).is_false()


func test_only_its_owner_knows_what_it_shells() -> void:
	_bombard(TARGET)
	assert_bool(_ship.to_dict(true).has("bombard_place")).is_true()
	assert_bool(_ship.to_dict(false).has("bombard_place")).is_false()
	assert_vector(Ship.from_dict(_ship.to_dict(true)).bombard_place).is_equal(TARGET)


func _bombard(place: Vector2) -> String:
	return _simulation.submit(FRENCH_ID, BombardSystem.bombard_order([_ship.id], place))
