extends GdUnitTestSuite
## La soute à armement : boulets et poudre, embarqués près d'un chantier naval, brûlés à chaque
## tir. Le joueur 1 est français, le 2 pirate.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const SEA: Vector2 = Vector2(700, 0)

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _port: Port


func before_test() -> void:
	_balance = TestBalance.sure_boarding(TestBalance.free_wood())
	_balance.ship_vision = 5000.0  # Le brouillard est testé à part.
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(60, 40), Vector2(0, 1400)], 1000,
		SeaMap.open_sea(), [Vector2.ZERO, Vector2(0, 1500)]
	), _balance)
	_state = _simulation._state
	_port = _state.ports_of(FRENCH_ID)[0]
	_port.add_building(Building.SHIPYARD, Vector2(-8, 0))
	_port.stockpile = {}


func test_each_ball_burns_one_shot_and_one_charge() -> void:
	var ship: Ship = _ship(SEA)
	_foe(SEA + Vector2(0, 15))
	_simulation.advance(Simulation.STEP)
	assert_int(_seen(ship).shots[Ammo.ROUND_SHOT]).is_equal(300 - 8)
	assert_int(_seen(ship).powder).is_equal(300 - 8)


## Les derniers boulets partent, même s'il n'y en a pas pour tous les canons.
func test_without_powder_or_shot_it_stops_and_its_owner_is_told_once() -> void:
	for is_dry_of_powder: bool in [true, false]:
		var ship: Ship = _ship(SEA)
		var foe: Ship = _foe(SEA + Vector2(0, 15))
		foe.hull = 1000.0
		foe.guns.clear()
		if is_dry_of_powder:
			ship.powder = 3
		else:
			ship.shots = {Ammo.ROUND_SHOT: 3}
		_simulation.take_events(FRENCH_ID)
		_simulation.take_events(PIRATE_ID)
		_simulation.advance(20.0)
		var events: Array[MatchEvent] = _simulation.take_events(FRENCH_ID)
		var balls: Array[int] = []
		for event: MatchEvent in _of(events, BroadsideSystem.LANDED):
			balls.append((event.data["hits"] as PackedByteArray).size())
		assert_array(balls).is_equal([3])
		var told: Array[MatchEvent] = _of(events, MagazineSystem.DRY)
		assert_int(told.size()).is_equal(1)
		assert_bool(told[0].data["has_powder"]).is_equal(not is_dry_of_powder)
		assert_array(_of(_simulation.take_events(PIRATE_ID), MagazineSystem.DRY)).is_empty()
		assert_str(_simulation.submit(
			FRENCH_ID, AttackSystem.attack_order([ship.id], foe.id)
		)).contains("poudre" if is_dry_of_powder else "boulets")
		# Ravitaillé, il tire de nouveau, et le prochain manque sera annoncé.
		ship.powder = 8
		ship.shots = {Ammo.ROUND_SHOT: 8}
		_simulation.advance(20.0)
		events = _simulation.take_events(FRENCH_ID)
		assert_int(_of(events, BroadsideSystem.LANDED).size()).is_equal(1)
		assert_int(_of(events, MagazineSystem.DRY).size()).is_equal(1)
		_state.ships.erase(ship.id)
		_state.ships.erase(foe.id)


## « Feu ! » sans munitions dit pourquoi rien ne part, et une salve commandée en brûle aussi.
func test_a_commanded_salvo_needs_ammunition() -> void:
	var ship: Ship = _ship(SEA)
	_foe(SEA + Vector2(0, 15)).guns.clear()
	ship.fire_stance = FireStance.ON_COMMAND
	_simulation.advance(1.0)
	assert_int(ship.powder).is_equal(300)
	assert_str(_simulation.submit(FRENCH_ID, FireStanceSystem.fire_order([ship.id]))).is_empty()
	_simulation.advance(1.0)
	assert_int(ship.powder).is_equal(292)
	ship.powder = 0
	_simulation.advance(20.0)
	assert_str(
		_simulation.submit(FRENCH_ID, FireStanceSystem.fire_order([ship.id]))
	).contains("poudre")


func test_chain_shot_wins_up_close_and_loses_far_away() -> void:
	var ship: Ship = _ship(SEA)
	for gun: int in [GunType.HEAVY_CANNON, GunType.GREAT_CULVERIN]:
		var reach: float = _balance.gun_reach(ship, gun)
		for share: float in [0.1, 0.3]:
			assert_float(_balance.ball_damage(ship, gun, Ammo.CHAIN_SHOT, reach * share)).is_greater(
				_balance.ball_damage(ship, gun, Ammo.ROUND_SHOT, reach * share)
			)
		for share: float in [0.7, 1.0]:
			assert_float(_balance.ball_damage(ship, gun, Ammo.CHAIN_SHOT, reach * share)).is_less(
				_balance.ball_damage(ship, gun, Ammo.ROUND_SHOT, reach * share)
			)
	# Là où il se tient pour attaquer, le chaîné vaut mieux.
	ship.shots = {Ammo.CHAIN_SHOT: 100}
	var place: float = _balance.attack_distance_of(ship)
	assert_float(_balance.ball_damage(ship, GunType.HEAVY_CANNON, Ammo.CHAIN_SHOT, place)).is_greater(
		_balance.ball_damage(ship, GunType.HEAVY_CANNON, Ammo.ROUND_SHOT, place)
	)


func test_the_player_chooses_the_shot_and_the_ship_falls_back_on_the_other() -> void:
	TestBalance.sure_shots(_balance)
	var ship: Ship = _ship(SEA)
	ship.shots = {Ammo.ROUND_SHOT: 100}
	assert_str(_choose(ship, Ammo.CHAIN_SHOT)).contains("Aucun boulet")
	ship.shots[Ammo.CHAIN_SHOT] = 5
	assert_str(_choose(ship, Ammo.CHAIN_SHOT)).is_empty()
	assert_int(_seen(ship).loaded_ammo()).is_equal(Ammo.CHAIN_SHOT)
	_foe(SEA + Vector2(0, 10)).guns.clear()
	_simulation.advance(Simulation.STEP)
	# Huit canons tirent : les 5 chaînés, puis 3 pleins.
	assert_dict(ship.shots).is_equal({Ammo.ROUND_SHOT: 97})
	assert_int(ship.loaded_ammo()).is_equal(Ammo.ROUND_SHOT)


func test_a_yard_makes_shot_and_a_near_ship_loads_and_unloads_it() -> void:
	var ship: Ship = _ship(Vector2(30, 0))
	ship.shots.clear()
	_port.stockpile = {Goods.WOOD: 1, Goods.STONE: 2}
	for ammo: int in Ammo.ALL:
		assert_str(_simulation.submit(
			FRENCH_ID, GunsmithSystem.forge_order(_port.id, ammo)
		)).is_empty()
	_simulation.advance(_balance.gun_batch_time * 2.0 + 0.2)
	assert_dict(_port.armory).is_equal({Ammo.ROUND_SHOT: 100, Ammo.CHAIN_SHOT: 100})
	assert_str(_load(ship, Ammo.CHAIN_SHOT)).is_empty()
	assert_dict(ship.shots).is_equal({Ammo.CHAIN_SHOT: 50})
	assert_str(_load(ship, Ammo.CHAIN_SHOT, true)).is_empty()
	assert_str(_load(ship, Ammo.CHAIN_SHOT)).contains("réserve")
	assert_str(_simulation.submit(
		FRENCH_ID, MagazineSystem.unload_order(ship.id, Ammo.CHAIN_SHOT)
	)).is_empty()
	assert_int(ship.shots[Ammo.CHAIN_SHOT]).is_equal(50)
	assert_int(_port.in_armory(Ammo.CHAIN_SHOT)).is_equal(50)
	_port.armory = {Ammo.ROUND_SHOT: 9999}
	_load(ship, Ammo.ROUND_SHOT, true)
	assert_int(ship.shot_count()).is_equal(300)
	assert_str(_load(ship, Ammo.ROUND_SHOT)).contains("pleine")
	# La soute est à part de la cale.
	assert_int(ship.used_holds(_balance)).is_equal(0)


func test_loading_needs_a_yard_nearby() -> void:
	_port.armory = {Ammo.ROUND_SHOT: 100}
	_port.stockpile = {Goods.GUNPOWDER: 5}
	var far: Ship = _ship(SEA)
	var near: Ship = _ship(Vector2(30, 0))
	for ship: Ship in [far, near]:
		ship.shots.clear()
		ship.powder = 0
	assert_str(_load(far, Ammo.ROUND_SHOT)).contains("chantier naval")
	assert_str(_powder(far)).contains("chantier naval")
	_port.remove_building(0)
	assert_str(_load(near, Ammo.ROUND_SHOT)).contains("chantier naval")
	assert_str(_powder(near)).contains("chantier naval")


func test_black_powder_fills_the_magazine() -> void:
	var ship: Ship = _ship(Vector2(30, 0))
	ship.powder = 0
	_port.stockpile = {Goods.GUNPOWDER: 5, Goods.WOOD: 9, Goods.STONE: 9}
	assert_str(_powder(ship)).is_empty()
	assert_int(ship.powder).is_equal(_balance.shots_per_powder)
	assert_int(_port.stock_of(Goods.GUNPOWDER)).is_equal(4)
	assert_str(_powder(ship, true)).is_empty()
	assert_int(ship.powder).is_equal(300)
	assert_dict(_port.stockpile).is_equal({Goods.GUNPOWDER: 2, Goods.WOOD: 9, Goods.STONE: 9})
	assert_str(_powder(ship)).contains("pleine")


## Dans chaque camp, du bois et de la pierre suffisent, mais coûtent plus que la poudrière.
func test_a_player_without_a_powder_mill_is_never_stuck() -> void:
	var ship: Ship = _ship(Vector2(30, 0))
	ship.powder = 0
	_port.stockpile = {Goods.WOOD: 2, Goods.STONE: 2}
	assert_str(_powder(ship)).is_empty()
	assert_int(ship.powder).is_equal(_balance.shots_per_powder)
	assert_int(_port.stock_of(Goods.WOOD) + _port.stock_of(Goods.STONE)).is_equal(0)
	assert_str(_powder(ship)).contains("Il manque")
	assert_int(Cost.units(_balance.bought_powder_cost)).is_greater(
		Cost.units(_balance.gunpowder_recipe)
	)
	for faction: int in [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]:
		for goods: int in _balance.bought_powder_cost:
			assert_bool(Goods.can_harvest(faction, goods)).is_true()


func test_who_starts_with_a_full_magazine() -> void:
	var flagship: Ship = _view(FRENCH_ID).own_ships()[0]
	assert_bool(flagship.is_flagship).is_true()
	assert_int(flagship.shot_count()).is_equal(300)
	assert_int(flagship.powder).is_equal(300)
	_state.players[FRENCH_ID].max_ships = 9
	_port.stockpile = {Goods.WOOD: 9, Goods.FOOD: 9}
	_simulation.submit(FRENCH_ID, ConstructionSystem.build_order(_port.id))
	_simulation.advance(_balance.ship_build_time + _balance.ship_launch_time + 1.0)
	for ship: Ship in _view(FRENCH_ID).own_ships():
		if not ship.is_flagship:
			assert_int(ship.shot_count() + ship.powder).is_equal(0)


func test_a_rival_never_learns_what_a_magazine_holds() -> void:
	var ship: Ship = _ship(SEA)
	var data: Dictionary = ship.to_dict(false)
	for key: String in ["shots", "powder", "ammo"]:
		assert_bool(data.has(key)).is_false()
	assert_int(_view(PIRATE_ID).ships[ship.id].shot_count()).is_equal(0)


func test_a_captured_ship_keeps_its_magazine() -> void:
	var prey: Ship = _ship(SEA)
	prey.guns.clear()
	prey.shots = {Ammo.CHAIN_SHOT: 40}
	prey.powder = 70
	prey.hull = 20.0
	var pirate: Ship = _foe(SEA + Vector2(5, 0))
	_state.players[PIRATE_ID].max_ships = 9
	_simulation.submit(PIRATE_ID, BoardingSystem.board_order([pirate.id], prey.id))
	_simulation.advance(6.0)
	assert_int(prey.owner_id).is_equal(PIRATE_ID)
	assert_dict(prey.shots).is_equal({Ammo.CHAIN_SHOT: 40})
	assert_int(prey.powder).is_equal(70)


func _ship(place: Vector2) -> Ship:
	return _state.add_ship(FRENCH_ID, place, 0.0, ShipClass.FRIGATE)


func _foe(place: Vector2) -> Ship:
	return _state.add_ship(PIRATE_ID, place, 0.0, ShipClass.FRIGATE)


func _choose(ship: Ship, ammo: int) -> String:
	return _simulation.submit(FRENCH_ID, MagazineSystem.choose_order([ship.id], ammo))


func _load(ship: Ship, ammo: int, is_all: bool = false) -> String:
	return _simulation.submit(FRENCH_ID, MagazineSystem.load_order(ship.id, ammo, is_all))


func _powder(ship: Ship, is_all: bool = false) -> String:
	return _simulation.submit(FRENCH_ID, MagazineSystem.powder_order(ship.id, is_all))


func _of(events: Array[MatchEvent], type: StringName) -> Array[MatchEvent]:
	return events.filter(func(event: MatchEvent) -> bool: return event.type == type)


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())


func _seen(ship: Ship) -> Ship:
	return _view(ship.owner_id).ships[ship.id]
