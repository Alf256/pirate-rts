extends GdUnitTestSuite
## Bordées. Tous les navires partent avec le cap 0 : bâbord est vers -Y.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const SPANISH_ID: int = 3
const VOLLEYS: int = 400
const PORTS: Array[Vector2] = [Vector2(-3000, 0), Vector2(-3000, 1500), Vector2(-3000, -1500)]

var _balance: Balance
var _near: float


func before_test() -> void:
	_balance = TestBalance.same_ships()
	_balance.port_cannon_damage = 0.0
	_balance.port_repair_per_second = 0.0
	_balance.ship_vision = 5000.0
	_near = _balance.gun_stats[GunType.SHORT].good_max * 0.8


# Chance et dégâts

## Le hasard de l'hôte suit la règle, à plusieurs niveaux, distances et sortes de canon.
func test_hits_follow_the_rule_over_many_shots(
	gun: int, level: int, distance: float, chance: float, _test_parameters := [
		[GunType.SHORT, 1, 15.0, 0.5],
		[GunType.SHORT, 3, 15.0, 0.66],
		[GunType.SHORT, 1, 30.0, 0.5 / 3.0],
		[GunType.SHORT, 3, 30.0, 0.22],
		[GunType.LONG, 1, 50.0, 0.5],
		[GunType.LONG, 3, 50.0, 0.66],
		[GunType.LONG, 1, 20.0, 0.5 / 3.0],
		[GunType.LONG, 1, 70.0, 0.5 / 3.0],
	]
) -> void:
	# Les navires n'ont encore que des canons courts : on leur donne les mesures des autres.
	_balance.gun_stats[GunType.SHORT] = _balance.gun_stats[gun]
	_balance.shot_damage = 0.0
	_balance.gun_reload_time = Simulation.STEP
	var simulation: Simulation = _simulation([Vector2.ZERO, Vector2(0, distance)])
	_ship(simulation, 1).level = level
	assert_float(
		_balance.broadside_chance(_ship(simulation, 1), distance)
	).is_equal_approx(chance, 0.001)
	simulation.advance(VOLLEYS * Simulation.STEP)
	var balls: int = 0
	var hits: int = 0
	for event: MatchEvent in _events(simulation, FRENCH_ID, BroadsideSystem.LANDED):
		if event.data["target_id"] == 2:
			balls += (event.data["hits"] as PackedByteArray).size()
			hits += (event.data["hits"] as PackedByteArray).count(1)
	assert_int(balls).is_greater(VOLLEYS * 7)
	assert_float(hits / float(balls)).is_equal_approx(chance, 0.04)


func test_damage_follows_the_distance_the_gun_and_the_ammo() -> void:
	var ship := Ship.new()
	var damage: Callable = func(gun: int, distance: float) -> float:
		return _balance.ball_damage(ship, gun, Ammo.ROUND_SHOT, distance)
	assert_float(damage.call(GunType.SHORT, 5.0)).is_greater(damage.call(GunType.SHORT, 30.0))
	assert_float(damage.call(GunType.SHORT, 5.0)).is_greater(damage.call(GunType.LONG, 5.0))
	assert_float(damage.call(GunType.LONG, 36.0)).is_greater(damage.call(GunType.SHORT, 36.0))
	var usual: float = damage.call(GunType.SHORT, 5.0)
	_balance.ammo_damage[Ammo.ROUND_SHOT] = [2.0, 2.0]
	assert_float(damage.call(GunType.SHORT, 5.0)).is_equal_approx(usual * 2.0, 0.001)


func test_only_the_balls_that_hit_hurt() -> void:
	var simulation: Simulation = _simulation([Vector2.ZERO, Vector2(0, _near)])
	simulation.advance(Simulation.STEP)
	var data: Dictionary = _landed_on(simulation, FRENCH_ID, 2)
	var hits: int = (data["hits"] as PackedByteArray).count(1)
	var damage: float = _balance.ball_damage(
		_ship(simulation, 1), GunType.SHORT, Ammo.ROUND_SHOT, _near
	)
	assert_int((data["places"] as PackedVector2Array).size()).is_equal(8)
	assert_float(_hull(simulation, 2)).is_equal_approx(_balance.max_hull - hits * damage, 0.001)


## Un boulet manqué tombe dans l'eau : même un navire collé à la cible n'a rien.
func test_a_missed_ball_hurts_nobody() -> void:
	_balance.hit_chance_base = 0.0
	var simulation: Simulation = _simulation(
		[Vector2.ZERO, Vector2(0, _near), Vector2(0, _near + 6.0)]
	)
	simulation.advance(_balance.gun_reload_time * 3.0)
	for id: int in [1, 2, 3]:
		assert_float(_hull(simulation, id)).is_equal(_balance.max_hull)
	var data: Dictionary = _landed_on(simulation, FRENCH_ID, 2)
	assert_int((data["hits"] as PackedByteArray).count(1)).is_equal(0)
	for place: Vector2 in data["places"]:
		assert_float(place.distance_to(data["position"] as Vector2)).is_between(
			BroadsideSystem.MISS_MIN - 0.01, BroadsideSystem.MISS_MAX + 0.01
		)


# Tir

func test_a_ship_fires_alone_on_each_side() -> void:
	TestBalance.sure_shots(_balance)
	var volley: float = TestBalance.volley(_balance)
	var simulation: Simulation = _simulation([Vector2.ZERO, Vector2(0, _near), Vector2(0, -_near)])
	simulation.advance(Simulation.STEP)
	for id: int in [2, 3]:
		assert_float(_hull(simulation, id)).is_equal(_balance.max_hull - volley)
	simulation.advance(_balance.gun_reload_time - 0.5)
	assert_float(_hull(simulation, 2)).is_equal(_balance.max_hull - volley)
	simulation.advance(0.5)
	assert_float(_hull(simulation, 2)).is_equal(_balance.max_hull - 2.0 * volley)


## Même en route vers ailleurs.
func test_a_moving_ship_still_fires() -> void:
	TestBalance.sure_shots(_balance)
	var simulation: Simulation = _simulation([Vector2.ZERO, Vector2(5, _near)])
	simulation.submit(FRENCH_ID, MovementSystem.move_order([1], Vector2(200, 0)))
	simulation.advance(Simulation.STEP)
	assert_float(_hull(simulation, 2)).is_less(_balance.max_hull)


func test_the_chosen_target_comes_before_a_closer_enemy() -> void:
	TestBalance.sure_shots(_balance)
	var simulation: Simulation = _simulation([Vector2.ZERO, Vector2(0, 10), Vector2(0, _near)])
	simulation.submit(FRENCH_ID, AttackSystem.attack_order([1], 3))
	simulation.advance(Simulation.STEP)
	assert_array(_targets(simulation)).contains([3]).not_contains([2])


func test_without_a_target_the_closest_enemy_is_shot() -> void:
	var simulation: Simulation = _simulation([Vector2.ZERO, Vector2(0, _near), Vector2(0, 10)])
	simulation.advance(Simulation.STEP)
	assert_array(_targets(simulation)).contains([3]).not_contains([2])


func test_it_does_not_reach_further_than_its_guns() -> void:
	TestBalance.sure_shots(_balance)
	for offset: float in [-1.0, 1.0]:
		var simulation: Simulation = _simulation(
			[Vector2.ZERO, Vector2(0, _balance.gun_stats[GunType.SHORT].reach + offset)]
		)
		simulation.advance(Simulation.STEP)
		assert_bool(_hull(simulation, 2) < _balance.max_hull).is_equal(offset < 0.0)


## Un baleinier ne couvre que 90 degrés, au milieu de chaque flanc.
func test_a_whaler_only_hits_abeam() -> void:
	TestBalance.sure_shots(_balance)
	for degrees: float in [-10.0, -40.0, -50.0, -90.0, -130.0, -140.0, 40.0, 50.0, 90.0, 140.0]:
		var simulation: Simulation = _simulation(
			[Vector2.ZERO, Vector2.from_angle(deg_to_rad(degrees)) * _near]
		)
		_ship(simulation, 1).ship_class = ShipClass.WHALER
		simulation.advance(Simulation.STEP)
		var is_abeam: bool = absf(absf(degrees) - 90.0) < 45.0
		assert_bool(_hull(simulation, 2) < _balance.max_hull).is_equal(is_abeam)


func test_only_the_owner_knows_the_wait() -> void:
	var simulation: Simulation = _simulation([Vector2.ZERO, Vector2(0, _near)])
	simulation.advance(Simulation.STEP)
	var own: Ship = _received(simulation, FRENCH_ID).ships[1]
	assert_float(own.starboard_reload).is_equal(_balance.gun_reload_time)
	assert_float(own.larboard_reload).is_equal(0.0)
	assert_float(_received(simulation, PIRATE_ID).ships[1].starboard_reload).is_equal(0.0)


# Brouillard. Le tireur a une bonne vue, sa cible non.

func test_a_hidden_shooter_cannot_be_deduced() -> void:
	var simulation: Simulation = _fight_in_fog(Vector2(0, 4000))
	var data: Dictionary = _landed_on(simulation, PIRATE_ID, 2)
	assert_array(data.keys()).contains_exactly_in_any_order(
		["target_id", "position", "places", "hits"]
	)
	for event: MatchEvent in _events(simulation, PIRATE_ID, BroadsideSystem.FIRED):
		assert_int(event.data["ship_id"]).is_not_equal(1)
	# Les gerbes tombent de tous les côtés, pas seulement derrière la cible.
	var before: int = 0
	var behind: int = 0
	for _volley: int in 40:
		simulation.advance(Simulation.STEP)
		data = _landed_on(simulation, PIRATE_ID, 2)
		for place: Vector2 in data["places"]:
			before += int(place.y < data["position"].y)
			behind += int(place.y > data["position"].y)
	assert_float(before / float(before + behind)).is_between(0.35, 0.65)


func test_who_sees_both_ships_knows_everything() -> void:
	var simulation: Simulation = _fight_in_fog(Vector2(0, 4000))
	assert_bool(_landed_on(simulation, FRENCH_ID, 2).has("from")).is_true()
	assert_array(_events(simulation, SPANISH_ID, BroadsideSystem.LANDED)).is_empty()
	assert_array(_events(simulation, SPANISH_ID, BroadsideSystem.FIRED)).is_empty()


## Il voit la fumée sur le flanc, sans apprendre où est la cible.
func test_who_sees_only_the_shooter_knows_nothing_of_the_target() -> void:
	var simulation: Simulation = _fight_in_fog(Vector2(0, -15))
	assert_array(_events(simulation, SPANISH_ID, BroadsideSystem.LANDED).filter(
		func(event: MatchEvent) -> bool: return event.data["target_id"] == 2
	)).is_empty()
	simulation.advance(1.0)
	var fired: Array = _events(simulation, SPANISH_ID, BroadsideSystem.FIRED).filter(
		func(event: MatchEvent) -> bool: return event.data["ship_id"] == 1
	)
	assert_array(fired).is_not_empty()
	for event: MatchEvent in fired:
		assert_array(event.data.keys()).contains_exactly_in_any_order(["ship_id", "from", "flank"])


# Navires sans joueur

func test_ships_without_a_player_follow_the_same_rule() -> void:
	_balance.hit_chance_base = 0.0
	var simulation: Simulation = _simulation([Vector2.ZERO])
	var state: Match = simulation._state
	var corsair: Ship = state.add_ship(Neutral.CORSAIRS, Vector2(0, _near))
	simulation.advance(_balance.gun_reload_time + 1.0)
	assert_float(maxf(corsair.larboard_reload, corsair.starboard_reload)).is_greater(0.0)
	assert_float(_hull(simulation, 1)).is_equal(_balance.max_hull)
	_balance.hit_chance_base = 1.0
	simulation.advance(_balance.gun_reload_time + 1.0)
	assert_float(_hull(simulation, 1)).is_less(_balance.max_hull)


## La cible est juste hors de vue du tireur, le navire 1 : un éclaireur la lui montre.
func _fight_in_fog(spanish: Vector2) -> Simulation:
	_balance.ship_vision = 18.0
	_balance.gun_reload_time = Simulation.STEP
	_balance.shot_damage = 0.0
	var simulation: Simulation = _simulation([Vector2.ZERO, Vector2(0, _near), spanish])
	var scout: Ship = simulation._state.add_ship(FRENCH_ID, Vector2(0, _near + 15.0))
	scout.larboard_reload = 1000.0
	scout.starboard_reload = 1000.0
	simulation.advance(Simulation.STEP)
	return simulation


func _simulation(positions: Array[Vector2]) -> Simulation:
	var factions: Array[int] = [Faction.FRENCH, Faction.PIRATE, Faction.SPANISH]
	var simulation := Simulation.new(
		MatchConfig.create(
			factions.slice(0, positions.size()), positions, _balance.target_score,
			SeaMap.open_sea(), PORTS.slice(0, positions.size())
		),
		_balance
	)
	simulation._state.dice.seed = 7
	return simulation


func _received(simulation: Simulation, player_id: int) -> PlayerView:
	return PlayerView.from_dict(simulation.view_for(player_id).to_dict())


func _ship(simulation: Simulation, id: int) -> Ship:
	return simulation._state.ships[id]


func _hull(simulation: Simulation, id: int) -> float:
	return _ship(simulation, id).hull


func _events(simulation: Simulation, player_id: int, type: StringName) -> Array[MatchEvent]:
	return simulation._state._events[player_id].filter(
		func(event: MatchEvent) -> bool: return event.type == type
	)


## La dernière bordée reçue par ce navire, telle que ce joueur l'apprend.
func _landed_on(simulation: Simulation, player_id: int, target_id: int) -> Dictionary:
	return _events(simulation, player_id, BroadsideSystem.LANDED).filter(
		func(event: MatchEvent) -> bool: return event.data["target_id"] == target_id
	).back().data


## Navires visés par le Français, tous joueurs confondus.
func _targets(simulation: Simulation) -> Array:
	return _events(simulation, FRENCH_ID, BroadsideSystem.LANDED).filter(
		func(event: MatchEvent) -> bool: return event.data["from"] == Vector2.ZERO
	).map(func(event: MatchEvent) -> int: return event.data["target_id"])
