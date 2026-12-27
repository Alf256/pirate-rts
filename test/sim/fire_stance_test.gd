extends GdUnitTestSuite
## Attitude de tir. Tous les navires partent avec le cap 0 : tribord est vers +Y.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const CLOSE := Vector2(0, 15)

var _balance: Balance
var _simulation: Simulation
var _own: Ship
var _enemy: Ship


func before_test() -> void:
	_balance = TestBalance.same_ships()
	_balance.port_cannon_damage = 0.0
	_balance.port_repair_per_second = 0.0
	_balance.shot_damage = 0.001
	_start(CLOSE)


func test_a_new_ship_fires_at_will() -> void:
	assert_int(_own.fire_stance).is_equal(FireStance.FREE)
	_simulation.advance(1.0)
	assert_int(_volleys(_own)).is_equal(1)


func test_on_hold_nothing_fires_even_under_fire_or_with_a_target() -> void:
	_choose([_own], FireStance.HOLD)
	_submit(AttackSystem.attack_order([_own.id], _enemy.id))
	_simulation.advance(_balance.gun_reload_time * 4.0)
	assert_int(_volleys(_enemy)).is_greater(2)
	assert_int(_volleys(_own)).is_equal(0)
	assert_int(_own.attack_target_id).is_equal(_enemy.id)


func test_on_command_each_order_fires_once() -> void:
	_choose([_own], FireStance.ON_COMMAND)
	_simulation.advance(_balance.gun_reload_time * 2.0)
	assert_int(_volleys(_own)).is_equal(0)
	_submit(FireStanceSystem.fire_order([_own.id]))
	_simulation.advance(_balance.gun_reload_time * 2.0)
	assert_int(_volleys(_own)).is_equal(1)
	_submit(FireStanceSystem.fire_order([_own.id]))
	_simulation.advance(1.0)
	assert_int(_volleys(_own)).is_equal(2)
	assert_str(
		_simulation.submit(FRENCH_ID, FireStanceSystem.fire_order([_own.id]))
	).is_equal("Canons en recharge")


## Un ordre refusé ne part pas quand une cible arrive enfin à portée.
func test_an_order_without_a_target_is_refused_and_forgotten() -> void:
	_start(Vector2(0, 90))
	_choose([_own], FireStance.ON_COMMAND)
	assert_str(
		_simulation.submit(FRENCH_ID, FireStanceSystem.fire_order([_own.id]))
	).is_equal("Aucune cible à portée")
	_simulation.advance(1.0)
	_enemy.position = CLOSE
	_simulation.advance(1.0)
	assert_int(_volleys(_own)).is_equal(0)


func test_a_group_takes_one_setting_and_fires_together() -> void:
	var mate: Ship = _simulation._state.add_ship(FRENCH_ID, Vector2(20, 0))
	var free: Ship = _simulation._state.add_ship(FRENCH_ID, Vector2(-300, 0))
	_choose([_own, mate], FireStance.ON_COMMAND)
	_simulation.advance(1.0)
	assert_int(_volleys(_own) + _volleys(mate)).is_equal(0)
	_submit(FireStanceSystem.fire_order([_own.id, mate.id, free.id]))
	_simulation.advance(1.0)
	assert_int(_volleys(_own)).is_equal(1)
	assert_int(_volleys(mate)).is_equal(1)
	assert_int(free.fire_stance).is_equal(FireStance.FREE)


func test_changing_the_setting_does_not_stop_the_ship() -> void:
	_submit(MovementSystem.move_order([_own.id], Vector2(-200, 0)))
	_choose([_own], FireStance.HOLD)
	assert_bool(_own.has_destination).is_true()


func test_unknown_settings_are_refused() -> void:
	var order: Order = FireStanceSystem.set_order([_own.id], FireStance.HOLD)
	order.text = "berserk"
	assert_str(_simulation.submit(FRENCH_ID, order)).is_not_empty()
	assert_str(_simulation.submit(
		PIRATE_ID, FireStanceSystem.set_order([_own.id], FireStance.HOLD)
	)).is_not_empty()
	assert_int(_own.fire_stance).is_equal(FireStance.FREE)


## Le joueur absent est défendu, et retrouve son réglage en revenant.
func test_the_setting_survives_an_absence() -> void:
	_choose([_own], FireStance.HOLD)
	_simulation.set_absent(FRENCH_ID, true)
	_simulation.advance(1.0)
	assert_int(_volleys(_own)).is_equal(1)
	_simulation.set_absent(FRENCH_ID, false)
	_simulation.advance(_balance.gun_reload_time * 2.0)
	assert_int(_volleys(_own)).is_equal(1)
	assert_int(_received(FRENCH_ID).ships[_own.id].fire_stance).is_equal(FireStance.HOLD)


func test_the_setting_survives_a_voyage() -> void:
	var edge: float = 400.0
	_simulation._state.map.bounds = Rect2(-edge, -edge, edge * 2.0, edge * 2.0)
	_own.position = Vector2(edge - 20.0, 0)
	_own.cargo = Goods.GOLD
	_choose([_own], FireStance.HOLD)
	_submit(MovementSystem.move_order([_own.id], Vector2(edge, 0)))
	_simulation.advance(30.0)
	assert_bool(_simulation._state.ships.has(_own.id)).is_false()
	assert_int(
		_received(FRENCH_ID).voyages[_own.id].ship.fire_stance
	).is_equal(FireStance.HOLD)
	_simulation.advance(_balance.voyage_time + 1.0)
	assert_int(_simulation._state.ships[_own.id].fire_stance).is_equal(FireStance.HOLD)


func test_an_enemy_does_not_know_the_setting() -> void:
	_choose([_own], FireStance.HOLD)
	assert_bool(_own.to_dict(false).has("fire_stance")).is_false()
	assert_int(_received(FRENCH_ID).ships[_own.id].fire_stance).is_equal(FireStance.HOLD)
	assert_int(_received(PIRATE_ID).ships[_own.id].fire_stance).is_equal(FireStance.FREE)


## Un réglage ne doit pas se lire comme le numéro d'un navire caché.
func test_no_setting_reveals_a_hidden_ship() -> void:
	_start(Vector2(0, 600))
	var mine: Ship = _simulation._state.add_ship(PIRATE_ID, Vector2(0, 620))
	for stance: int in FireStance.ALL:
		assert_str(_simulation.submit(
			PIRATE_ID, FireStanceSystem.set_order([mine.id], stance)
		)).is_empty()
	_choose([_own], FireStance.ON_COMMAND)
	_balance.ship_vision = 5.0
	_enemy.position = CLOSE
	assert_str(
		_simulation.submit(FRENCH_ID, FireStanceSystem.fire_order([_own.id]))
	).is_equal("Aucune cible à portée")


## Le nouveau propriétaire n'hérite pas du réglage. Avant, celui qui aborde retient ses canons.
func test_a_captured_ship_fires_at_will_and_was_spared() -> void:
	_choose([_own], FireStance.HOLD)
	_own.is_flagship = false
	_own.hull = _balance.max_hull_of(_own) * 0.3
	_own.position = _enemy.position + Vector2(0, -4)
	assert_str(
		_simulation.submit(PIRATE_ID, BoardingSystem.board_order([_enemy.id], _own.id))
	).is_empty()
	_simulation.advance(20.0)
	assert_int(_own.owner_id).is_equal(PIRATE_ID)
	assert_int(_own.fire_stance).is_equal(FireStance.FREE)
	assert_int(_volleys(_enemy)).is_equal(0)


func _start(enemy: Vector2) -> void:
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2.ZERO, enemy], _balance.target_score,
		SeaMap.open_sea(), [Vector2(-150, -150), Vector2(-150, 150)]
	), _balance)
	_own = _simulation._state.ships[1]
	_enemy = _simulation._state.ships[2]


func _choose(ships: Array[Ship], stance: int) -> void:
	var ids: Array[int] = []
	for ship: Ship in ships:
		ids.append(ship.id)
	_submit(FireStanceSystem.set_order(ids, stance))


func _submit(order: Order) -> void:
	assert_str(_simulation.submit(FRENCH_ID, order)).is_empty()


func _volleys(ship: Ship) -> int:
	return _simulation._state._events[ship.owner_id].filter(func(event: MatchEvent) -> bool:
		return event.type == BroadsideSystem.FIRED and event.data["ship_id"] == ship.id
	).size()


func _received(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())
