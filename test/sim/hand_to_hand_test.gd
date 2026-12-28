extends GdUnitTestSuite
## Des tireurs attaqués à l'arme blanche se battent au corps à corps. Le joueur 1 est français,
## le 2 pirate.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const FIELD: Vector2 = Vector2(300, 300)
## Au contact.
const CLOSE := Vector2(3, 0)

var _balance: Balance
var _simulation: Simulation
var _state: Match


func before_test() -> void:
	_balance = Balance.new()
	_balance.storm_count = 0
	_simulation = TestFleet.without_flagships(Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(0, -300), Vector2(600, -300)],
		1000, SeaMap.open_sea(), [Vector2.ZERO, Vector2(600, 0)]
	), _balance))
	_state = _simulation._state


func test_guns_attacked_by_blades_must_fight_hand_to_hand() -> void:
	var guns: Soldiers = _add(FRENCH_ID, FIELD, SoldiersWeapon.MUSKET)
	# Un tireur plus loin ne les distrait pas de l'homme qui les frappe.
	_add(PIRATE_ID, FIELD - Vector2(15, 0), SoldiersWeapon.LONG_RIFLE)
	_add(PIRATE_ID, FIELD + CLOSE, SoldiersWeapon.SABRE)
	_simulation.advance(1.0)
	assert_bool(guns.is_hand_to_hand).is_true()
	assert_bool(_simulation.view_for(PIRATE_ID).soldiers[guns.id].is_hand_to_hand).is_true()
	var blows: Array[MatchEvent] = _blows_of(guns)
	assert_array(blows).is_not_empty()
	for blow: MatchEvent in blows:
		assert_bool(blow.data["is_hand_to_hand"]).is_true()
		assert_vector(blow.data["to"]).is_equal(FIELD + CLOSE)


func test_the_club_of_a_warrior_forces_them_too() -> void:
	var guns: Soldiers = _add(FRENCH_ID, FIELD, SoldiersWeapon.MUSKET)
	_add(PIRATE_ID, FIELD + CLOSE, SoldiersWeapon.WAR_CLUB)
	_simulation.advance(0.5)
	assert_bool(guns.is_hand_to_hand).is_true()


func test_they_take_their_gun_back_once_the_blades_are_gone() -> void:
	var guns: Soldiers = _add(FRENCH_ID, FIELD, SoldiersWeapon.MUSKET)
	var blades: Soldiers = _add(PIRATE_ID, FIELD + CLOSE, SoldiersWeapon.SABRE)
	_simulation.advance(0.5)
	assert_bool(guns.is_hand_to_hand).is_true()
	blades.position = FIELD + Vector2(15, 0)
	_simulation.advance(0.1)
	assert_bool(guns.is_hand_to_hand).is_false()


func test_other_guns_at_the_same_distance_do_not_force_them() -> void:
	var guns: Soldiers = _add(FRENCH_ID, FIELD, SoldiersWeapon.MUSKET)
	_add(PIRATE_ID, FIELD + CLOSE, SoldiersWeapon.LONG_RIFLE)
	_simulation.advance(0.5)
	assert_bool(guns.is_hand_to_hand).is_false()


func test_they_may_still_retreat() -> void:
	var guns: Soldiers = _add(FRENCH_ID, FIELD, SoldiersWeapon.MUSKET)
	_add(PIRATE_ID, FIELD + CLOSE, SoldiersWeapon.SABRE)
	_simulation.advance(0.5)
	_simulation.submit(FRENCH_ID, SoldiersSystem.move_order(guns.id, FIELD - Vector2(60, 0)))
	_simulation.advance(1.0)
	assert_bool(guns.has_destination).is_true()
	assert_bool(guns.is_hand_to_hand).is_false()


func test_a_blade_still_wins_at_close_quarters_and_gunners_fight_badly() -> void:
	var losses: Dictionary[int, int] = {}
	for weapon: int in [SoldiersWeapon.MUSKET, SoldiersWeapon.CANNON]:
		_state.soldiers.clear()
		_add(FRENCH_ID, FIELD, weapon).count = 4
		var blades: Soldiers = _add(PIRATE_ID, FIELD + CLOSE, SoldiersWeapon.SABRE)
		_simulation.advance(20.0)
		assert_int(_state.soldiers.size()).is_equal(1)
		assert_int(blades.count).is_greater(0)
		losses[weapon] = _balance.soldiers_per_unit - blades.count
	assert_int(losses[SoldiersWeapon.CANNON]).is_less_equal(losses[SoldiersWeapon.MUSKET])


func _add(owner_id: int, place: Vector2, weapon: int) -> Soldiers:
	return _state.add_soldiers(owner_id, place, weapon)


func _blows_of(unit: Soldiers) -> Array[MatchEvent]:
	return _simulation.take_events(FRENCH_ID).filter(func(event: MatchEvent) -> bool:
		return event.type == LandCombatSystem.FIRED and event.data["soldiers_id"] == unit.id
	)
