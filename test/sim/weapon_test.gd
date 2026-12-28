extends GdUnitTestSuite
## Armes et niveaux des soldats. Le joueur 1 est français, le 2 pirate, le 3 espagnol.
## Sans île, on marche partout sauf dans les ports et les bâtiments.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const SPANISH_ID: int = 3
const FRENCH_PORT: Vector2 = Vector2(0, 0)
const FIELD: Vector2 = Vector2(300, 300)

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _port: Port


func before_test() -> void:
	_balance = Balance.new()
	_balance.storm_count = 0
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE, Faction.SPANISH],
		[Vector2(0, -300), Vector2(600, -300), Vector2(-600, -300)],
		1000, SeaMap.open_sea(), [FRENCH_PORT, Vector2(600, 0), Vector2(-600, 0)]
	), _balance)
	_state = _simulation._state
	_port = _state.ports_of(FRENCH_ID)[0]
	TestMaps.add_barracks(_state)


func test_each_side_has_two_weapons_with_a_different_use() -> void:
	var seen: Array[int] = []
	for player: Player in _state.players.values():
		var weapons: Array[int] = SoldiersWeapon.of_faction(player.faction)
		assert_array(weapons).has_size(2)
		assert_array(seen).not_contains(weapons)
		seen.append_array(weapons)
		var unit: Soldiers = _add(player.id, FIELD)
		assert_int(unit.weapon).is_equal(weapons[0])
		var reach: float = _balance.soldiers_range_of(unit)
		unit.weapon = weapons[1]
		assert_float(_balance.soldiers_range_of(unit)).is_less(reach * 0.7)


func test_a_weapon_is_changed_at_a_barracks_for_free() -> void:
	var unit: Soldiers = _add(FRENCH_ID, Vector2(100, 0))
	var order: Order = WeaponSystem.equip_order(unit.id, SoldiersWeapon.GRENADES)
	_port.stockpile = {}
	assert_str(_simulation.submit(FRENCH_ID, order)).contains("près d'un de vos lieux de recrutement")
	unit.position = Vector2(20, 0)
	assert_str(_simulation.submit(PIRATE_ID, order)).is_equal("Ces soldats ne sont pas à vous")
	assert_str(_simulation.submit(
		FRENCH_ID, WeaponSystem.equip_order(unit.id, SoldiersWeapon.SABRE)
	)).contains("Un autre camp")
	assert_str(_simulation.submit(FRENCH_ID, order)).is_empty()
	assert_str(_simulation.submit(FRENCH_ID, order)).contains("déjà cette arme")
	assert_int(_view(FRENCH_ID).soldiers[unit.id].weapon).is_equal(SoldiersWeapon.GRENADES)


func test_changing_weapons_again_and_again_takes_nothing_and_never_shoots_sooner() -> void:
	var unit: Soldiers = _add(FRENCH_ID, Vector2(20, 0))
	_port.stockpile = {}
	for goods: int in Goods.ALL:
		_port.stockpile[goods] = 5
	var stock: Dictionary[int, int] = _port.stockpile.duplicate()
	for weapon: int in [
		SoldiersWeapon.GRENADES, SoldiersWeapon.MUSKET, SoldiersWeapon.GRENADES,
		SoldiersWeapon.MUSKET,
	]:
		var wait: float = unit.reload
		assert_str(
			_simulation.submit(FRENCH_ID, WeaponSystem.equip_order(unit.id, weapon))
		).is_empty()
		assert_int(unit.weapon).is_equal(weapon)
		assert_float(unit.reload).is_greater_equal(
			maxf(wait, _balance.soldiers_reload_time_of(unit))
		)
	assert_dict(_port.stockpile).is_equal(stock)


func test_the_long_rifle_outranges_the_musket() -> void:
	var ours: Soldiers = _add(FRENCH_ID, FIELD)
	var theirs: Soldiers = _add(PIRATE_ID, FIELD + Vector2(25, 0))
	_simulation.advance(10.0)
	assert_int(ours.count).is_less(_balance.soldiers_per_unit)
	assert_int(theirs.count).is_equal(_balance.soldiers_per_unit)


func test_blades_win_once_they_reach_the_guns() -> void:
	for duel: Array in [
		[PIRATE_ID, SoldiersWeapon.SABRE, FRENCH_ID], [SPANISH_ID, SoldiersWeapon.SWORD, FRENCH_ID],
	]:
		_state.soldiers.clear()
		var blades: Soldiers = _add(duel[0] as int, FIELD)
		blades.weapon = duel[1]
		var guns: Soldiers = _add(duel[2] as int, FIELD + Vector2(20, 0))
		assert_str(_attack(blades, guns.position)).is_empty()
		_simulation.submit(blades.owner_id, SoldiersSystem.run_order(blades.id))
		_simulation.advance(40.0)
		assert_bool(_state.soldiers.has(guns.id)).is_false()
		assert_int(blades.count).is_greater(0)


func test_a_blade_cannot_reach_a_ship_but_grenades_hurt_it_more() -> void:
	var ship: Ship = _state.ships.values()[1]
	ship.position = FIELD + Vector2(11, 0)
	var spanish: Soldiers = _add(SPANISH_ID, FIELD)
	spanish.weapon = SoldiersWeapon.SWORD
	assert_str(_attack(spanish, ship.position)).is_equal("Une arme de contact n'atteint pas un navire")
	_state.soldiers.clear()
	var unit: Soldiers = _add(FRENCH_ID, FIELD)
	unit.weapon = SoldiersWeapon.GRENADES
	var hull: float = ship.hull
	_simulation.advance(0.1)
	assert_float(hull - ship.hull).is_greater(_balance.soldiers_per_unit * 1.2)


func test_grenades_bring_a_building_down_faster_and_blades_can_too() -> void:
	var times: Dictionary[int, float] = {}
	var place := Vector2(600, 40)
	var target: Port = _state.ports_of(PIRATE_ID)[0]
	_balance.port_cannon_soldiers_hit = 0.0
	for weapon: int in [SoldiersWeapon.MUSKET, SoldiersWeapon.GRENADES, SoldiersWeapon.SWORD]:
		_state.soldiers.clear()
		target.add_building(Building.TOWER, place)
		var unit: Soldiers = _add(
			SPANISH_ID if weapon == SoldiersWeapon.SWORD else FRENCH_ID, place + Vector2(0, 12)
		)
		unit.weapon = weapon
		assert_str(_attack(unit, place)).is_empty()
		times[weapon] = 0.0
		while target.has_building(Building.TOWER) and times[weapon] < 120.0:
			_simulation.advance(1.0)
			times[weapon] += 1.0
	assert_float(times[SoldiersWeapon.GRENADES]).is_less(times[SoldiersWeapon.MUSKET] * 0.6)
	assert_float(times[SoldiersWeapon.SWORD]).is_less(80.0)


func test_soldiers_gain_levels_by_fighting_and_keep_them() -> void:
	var unit: Soldiers = _add(FRENCH_ID, Vector2(20, 0))
	var foe: Soldiers = _add(PIRATE_ID, Vector2(35, 0))
	foe.reload = 1000.0
	# Un témoin, hors de portée de tous.
	_add(PIRATE_ID, Vector2(75, 0))
	_simulation.advance(16.0)
	assert_int(unit.experience).is_greater_equal(4)
	assert_int(unit.level).is_equal(2)
	assert_int(foe.level).is_equal(1)
	assert_float(_balance.soldiers_strength(unit)).is_greater(float(unit.count))
	var seen: Soldiers = _view(PIRATE_ID).soldiers[unit.id]
	assert_int(seen.level).is_equal(2)
	assert_int(seen.experience).is_equal(0)
	assert_int(_view(FRENCH_ID).soldiers[unit.id].experience).is_equal(unit.experience)
	_state.soldiers.erase(foe.id)
	_port.stockpile = {Goods.FOOD: 9}
	unit.count = 1
	_simulation.advance(6.0)
	assert_str(_simulation.submit(
		FRENCH_ID, WeaponSystem.equip_order(unit.id, SoldiersWeapon.GRENADES)
	)).is_empty()
	assert_str(_simulation.submit(FRENCH_ID, LandCombatSystem.refill_order(unit.id))).is_empty()
	_simulation.advance(60.0)
	assert_int(unit.count).is_equal(_balance.soldiers_per_unit)
	assert_int(unit.level).is_equal(2)


func test_wrecking_a_building_teaches_but_scaring_a_cart_does_not() -> void:
	_balance.port_cannon_soldiers_hit = 0.0
	var target: Port = _state.ports_of(PIRATE_ID)[0]
	var place := Vector2(600, 40)
	var unit: Soldiers = _add(FRENCH_ID, place + Vector2(0, 15))
	_simulation.advance(0.1)
	var cart: SiteCart = _state.site_carts_of(target)[0]
	cart.road = [unit.position + Vector2(5, 0), target.position]
	cart.walked = 0.1
	cart.step = SiteCart.Step.OUT
	cart.position = cart.road[0]
	_simulation.advance(1.0)
	assert_bool(cart.is_fleeing()).is_true()
	assert_int(unit.experience).is_equal(0)
	target.add_building(Building.TOWER, place)
	_attack(unit, place)
	_simulation.advance(60.0)
	assert_int(unit.experience).is_equal(_balance.soldiers_wreck_experience)


func _add(player_id: int, place: Vector2) -> Soldiers:
	return _state.add_soldiers(player_id, place)


func _attack(unit: Soldiers, place: Vector2) -> String:
	return _simulation.submit(unit.owner_id, LandCombatSystem.attack_order(unit.id, place))


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())
