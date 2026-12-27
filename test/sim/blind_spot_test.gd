extends GdUnitTestSuite
## Angles morts : un flanc ne tire que dans son arc. Cap 0 : la proue est vers +X, bâbord vers -Y.

const PORTS: Array[Vector2] = [Vector2(-3000, 0), Vector2(-3000, 1500)]
const DISTANCE: float = 19.0

var _balance: Balance


func before_test() -> void:
	_balance = TestBalance.same_ships()
	_balance.port_cannon_damage = 0.0
	_balance.port_repair_per_second = 0.0
	_balance.shot_damage = 0.0


func test_a_flank_fires_only_in_its_arc(
	degrees: float, is_covered: bool, _test_parameters := [
		[0.0, false], [30.0, false], [40.0, true], [90.0, true], [140.0, true], [150.0, false],
		[180.0, false], [-30.0, false], [-40.0, true], [-90.0, true], [-150.0, false],
	]
) -> void:
	var simulation: Simulation = _facing(degrees)
	simulation.advance(1.0)
	assert_int(_volleys(simulation)).is_equal(1 if is_covered else 0)


## Sans ordre, un ennemi droit devant est à l'abri ; attaqué, il ne l'est plus : le navire tourne.
func test_an_attacker_turns_until_its_flank_bears(
	degrees: float, _test_parameters := [[0.0], [20.0], [180.0], [-170.0]]
) -> void:
	var simulation: Simulation = _facing(degrees)
	simulation.submit(1, AttackSystem.attack_order([1], 2))
	simulation.advance(30.0)
	assert_int(_volleys(simulation)).is_greater(1)
	var ship: Ship = simulation._state.ships[1]
	assert_bool(_balance.is_abeam(ship, simulation._state.ships[2].position)).is_true()


## Un navire à l'ancre ne tourne pas : son angle mort reste où il est.
func test_an_anchored_ship_does_not_turn() -> void:
	var simulation: Simulation = _facing(0.0)
	var ship: Ship = simulation._state.ships[1]
	ship.anchor = 1.0
	ship.attack_target_id = 2
	simulation.advance(0.2)
	assert_float(ship.heading).is_equal(0.0)


## Le second navire est à cet angle de la proue du premier, et ne tire pas.
func _facing(degrees: float) -> Simulation:
	var place: Vector2 = Vector2.from_angle(deg_to_rad(degrees)) * DISTANCE
	var simulation := TestFleet.without_flagships(Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.SPANISH], [Vector2.ZERO, place], 100000, SeaMap.open_sea(), PORTS
	), _balance))
	simulation._state.ships[2].fire_stance = FireStance.HOLD
	return simulation


func _volleys(simulation: Simulation) -> int:
	return simulation.take_events(1).filter(func(event: MatchEvent) -> bool:
		return event.type == BroadsideSystem.FIRED and event.data["ship_id"] == 1
	).size()
