extends GdUnitTestSuite
## Les canons : fabriqués au chantier naval, gardés au port, embarqués sur un navire proche.
## Le joueur 1 est français, le 2 pirate, le 3 espagnol.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 2
const SPANISH_ID: int = 3
const SIDES: Array[int] = [FRENCH_ID, PIRATE_ID, SPANISH_ID]
const SEA: Vector2 = Vector2(700, 0)

var _balance: Balance
var _simulation: Simulation
var _state: Match


func before_test() -> void:
	_balance = TestBalance.sure_boarding(TestBalance.free_wood())
	_balance.ship_vision = 5000.0  # Le brouillard est testé à part.
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE, Faction.SPANISH],
		[Vector2(60, 40), Vector2(0, 1400), Vector2(0, -1400)], 1000, SeaMap.open_sea(),
		[Vector2.ZERO, Vector2(0, 1500), Vector2(0, -1500)]
	), _balance)
	_state = _simulation._state
	for player_id: int in SIDES:
		_port(player_id).add_building(Building.SHIPYARD, _port(player_id).position + Vector2(-8, 0))
		_port(player_id).stockpile = {Goods.WOOD: 20, Goods.STONE: 20}


func test_every_side_forges_mounts_and_unmounts_its_own_guns() -> void:
	var names: Array[String] = []
	for player_id: int in SIDES:
		var ship: Ship = _bare(player_id)
		for gun: int in GunType.of_faction(_state.players[player_id].faction):
			names.append(GunType.NAMES[gun])
			assert_str(_forge(player_id, gun)).is_empty()
			assert_int(_seen_port(player_id).in_armory(gun)).is_equal(0)
			_simulation.advance(_balance.gun_batch_time + 0.1)
			assert_int(_seen_port(player_id).in_armory(gun)).is_equal(_balance.gun_batch)
			assert_str(_mount(ship, gun)).is_empty()
			assert_dict(_seen(player_id, ship).guns).is_equal({gun: 1})
			assert_str(_mount(ship, gun, true)).is_empty()
			assert_dict(_seen(player_id, ship).guns).is_equal({gun: 5})
			assert_str(_unmount(ship, gun)).is_empty()
			assert_int(ship.guns[gun]).is_equal(4)
			assert_int(_port(player_id).in_armory(gun)).is_equal(1)
			assert_str(_unmount(ship, gun, true)).is_empty()
			assert_dict(ship.guns).is_empty()
			assert_int(_port(player_id).in_armory(gun)).is_equal(5)
			assert_str(_unmount(ship, gun)).contains("n'a pas ce canon")
	assert_array(names).is_equal([
		"Canon de 24 livres", "Grande couleuvrine", "Pierrier", "Sacre", "Pedrero", "Culebrina",
	])
	assert_str(_forge(FRENCH_ID, GunType.SAKER)).contains("Votre camp")


func test_batches_are_paid_at_once_and_made_one_after_the_other() -> void:
	_port(FRENCH_ID).stockpile = {Goods.WOOD: 2, Goods.STONE: 3}
	assert_str(_forge(FRENCH_ID, GunType.HEAVY_CANNON)).is_empty()
	assert_str(_forge(FRENCH_ID, GunType.GREAT_CULVERIN)).is_empty()
	assert_int(_port(FRENCH_ID).stock_of(Goods.STONE)).is_equal(0)
	assert_str(_forge(FRENCH_ID, GunType.HEAVY_CANNON)).contains("Il manque")
	_simulation.advance(_balance.gun_batch_time + 0.1)
	assert_dict(_port(FRENCH_ID).armory).is_equal({GunType.HEAVY_CANNON: 5})
	_simulation.advance(_balance.gun_batch_time + 0.1)
	assert_int(_port(FRENCH_ID).in_armory(GunType.GREAT_CULVERIN)).is_equal(5)
	assert_array(_port(FRENCH_ID).forge_queue).is_empty()


## Aucun prix ne demande ce que ce camp ne peut pas se procurer.
func test_no_price_asks_for_what_a_side_cannot_get() -> void:
	for reach: int in _balance.gun_cost:
		for faction: int in [Faction.FRENCH, Faction.PIRATE, Faction.SPANISH]:
			for goods: int in _balance.gun_cost[reach]:
				assert_bool(Goods.can_obtain(faction, goods)).is_true()


func test_a_ship_never_carries_more_guns_than_its_class_allows() -> void:
	var limits: Dictionary[int, int] = {
		ShipClass.NONE: 15, ShipClass.SMALL: 5, ShipClass.FRIGATE: 15, ShipClass.GALLEON: 15,
		ShipClass.SHIP_OF_THE_LINE: 30, ShipClass.WHALER: 0,
	}
	for ship_class: int in limits:
		var ship: Ship = _bare(FRENCH_ID, ship_class)
		_port(FRENCH_ID).armory = {GunType.HEAVY_CANNON: 4, GunType.GREAT_CULVERIN: 40}
		_mount(ship, GunType.HEAVY_CANNON, true)
		_mount(ship, GunType.GREAT_CULVERIN, true)
		assert_int(ship.gun_count()).is_equal(limits[ship_class])
		if ship_class == ShipClass.WHALER:
			assert_str(_mount(ship, GunType.GREAT_CULVERIN)).contains("baleinier")
		else:
			# Les deux sortes se mélangent.
			assert_int(ship.guns.size()).is_equal(2)
			assert_str(_mount(ship, GunType.GREAT_CULVERIN)).contains("au maximum")
		_state.ships.erase(ship.id)


func test_more_guns_make_a_ship_slower() -> void:
	var ways: Array[float] = []
	for count: int in [0, 5, 15]:
		var ship: Ship = _bare(FRENCH_ID, ShipClass.FRIGATE, SEA)
		if count > 0:
			ship.guns = {GunType.HEAVY_CANNON: count}
		_simulation.submit(FRENCH_ID, MovementSystem.move_order([ship.id], SEA + Vector2(900, 0)))
		_simulation.advance(5.0)
		ways.append(ship.position.x - SEA.x)
		_state.ships.erase(ship.id)
	assert_float(ways[1]).is_less(ways[0])
	assert_float(ways[2]).is_less(ways[1])


func test_a_ship_without_guns_never_fires_nor_attacks() -> void:
	var ship: Ship = _bare(FRENCH_ID, ShipClass.FRIGATE, SEA)
	var foe: Ship = _bare(PIRATE_ID, ShipClass.FRIGATE, SEA + Vector2(0, 15))
	var hull: float = foe.hull
	assert_str(_simulation.submit(
		FRENCH_ID, AttackSystem.attack_order([ship.id], foe.id)
	)).contains("Sans canon")
	_simulation.take_events(FRENCH_ID)
	_simulation.advance(10.0)
	assert_float(foe.hull).is_equal(hull)
	assert_array(_simulation.take_events(FRENCH_ID).filter(
		func(event: MatchEvent) -> bool: return event.type == BroadsideSystem.FIRED
	)).is_empty()
	ship.guns = {GunType.HEAVY_CANNON: 1}
	assert_str(_simulation.submit(
		FRENCH_ID, AttackSystem.attack_order([ship.id], foe.id)
	)).is_empty()


## Seul un navire construit sort désarmé.
func test_a_built_ship_leaves_the_yard_without_guns() -> void:
	_state.players[FRENCH_ID].max_ships = 9
	_port(FRENCH_ID).stockpile = {Goods.WOOD: 9, Goods.FOOD: 9, Goods.STONE: 9}
	_simulation.submit(FRENCH_ID, ConstructionSystem.build_order(_port(FRENCH_ID).id))
	_simulation.advance(_balance.ship_build_time + _balance.ship_launch_time + 1.0)
	var counts: Dictionary[bool, int] = {}
	for ship: Ship in _view(FRENCH_ID).own_ships():
		counts[ship.is_flagship] = ship.gun_count()
	assert_dict(counts).is_equal({true: 15, false: 0})


func test_nothing_works_without_a_shipyard() -> void:
	var ship: Ship = _bare(FRENCH_ID)
	var port: Port = _port(FRENCH_ID)
	port.armory = {GunType.HEAVY_CANNON: 5}
	assert_str(_mount(ship, GunType.HEAVY_CANNON)).is_empty()
	port.remove_building(port.buildings.find(Building.SHIPYARD))
	for refusal: String in [
		_forge(FRENCH_ID, GunType.HEAVY_CANNON), _mount(ship, GunType.HEAVY_CANNON),
		_unmount(ship, GunType.HEAVY_CANNON),
	]:
		assert_str(refusal).contains("chantier naval")


func test_a_ship_far_from_the_yard_cannot_be_armed() -> void:
	var ship: Ship = _bare(FRENCH_ID, ShipClass.SMALL, SEA)
	_port(FRENCH_ID).armory = {GunType.HEAVY_CANNON: 5}
	assert_str(_mount(ship, GunType.HEAVY_CANNON)).contains("près d'un de vos ports")
	assert_str(_simulation.submit(
		PIRATE_ID, GunsmithSystem.mount_order(ship.id, GunType.HEAVY_CANNON)
	)).contains("pas à vous")


## Un chantier détruit interrompt le travail ; rebâti, il le reprend.
func test_work_waits_for_a_standing_shipyard() -> void:
	var port: Port = _port(FRENCH_ID)
	_forge(FRENCH_ID, GunType.HEAVY_CANNON)
	port.remove_building(port.buildings.find(Building.SHIPYARD))
	_simulation.advance(_balance.gun_batch_time * 2.0)
	assert_dict(port.armory).is_empty()
	port.add_building(Building.SHIPYARD, port.position + Vector2(-8, 0))
	_simulation.advance(_balance.gun_batch_time + 0.1)
	assert_int(port.in_armory(GunType.HEAVY_CANNON)).is_equal(5)


func test_a_rival_sees_the_guns_of_a_ship_but_not_those_of_a_port() -> void:
	var port: Port = _port(FRENCH_ID)
	port.armory = {GunType.HEAVY_CANNON: 5}
	_forge(FRENCH_ID, GunType.GREAT_CULVERIN)
	var ship: Ship = _state.add_ship(FRENCH_ID, SEA)
	var rival: PlayerView = _view(PIRATE_ID)
	assert_int(rival.ships[ship.id].gun_count()).is_equal(15)
	assert_dict(rival.ports[port.id].armory).is_empty()
	assert_array(rival.ports[port.id].forge_queue).is_empty()
	assert_float(rival.ports[port.id].forge_time_left).is_equal(0.0)
	assert_dict(port.to_dict(false)).not_contains_keys(["armory", "forge_queue", "forge_time_left"])
	assert_array(_seen_port(FRENCH_ID).forge_queue).is_equal([GunType.GREAT_CULVERIN])


func test_a_captured_ship_keeps_its_guns_and_a_captured_port_its_store() -> void:
	var prey: Ship = _state.add_ship(SPANISH_ID, SEA, 0.0, ShipClass.FRIGATE)
	var pirate: Ship = _state.add_ship(PIRATE_ID, SEA + Vector2(5, 0))
	prey.hull = 40.0
	_simulation.submit(PIRATE_ID, BoardingSystem.board_order([pirate.id], prey.id))
	_state.players[PIRATE_ID].max_ships = 9
	_simulation.advance(6.0)
	assert_int(prey.owner_id).is_equal(PIRATE_ID)
	assert_dict(prey.guns).is_equal({GunType.PEDRERO: 15})
	var port: Port = _port(FRENCH_ID)
	_forge(FRENCH_ID, GunType.HEAVY_CANNON)
	port.armory = {GunType.HEAVY_CANNON: 5}
	_state.transfer_port(port, PIRATE_ID)
	assert_dict(port.armory).is_equal({GunType.HEAVY_CANNON: 5})
	assert_array(port.forge_queue).is_empty()


func test_a_new_whaler_leaves_its_guns_at_the_port() -> void:
	var ship: Ship = _bare(FRENCH_ID)
	ship.guns = {GunType.HEAVY_CANNON: 3, GunType.GREAT_CULVERIN: 2}
	ship.experience = 3
	_port(FRENCH_ID).stockpile[Goods.CLOTH] = 1
	assert_str(_simulation.submit(
		FRENCH_ID, ShipClassSystem.choose_order(ship.id, ShipClass.WHALER)
	)).is_empty()
	assert_dict(ship.guns).is_empty()
	assert_dict(_port(FRENCH_ID).armory).is_equal(
		{GunType.HEAVY_CANNON: 3, GunType.GREAT_CULVERIN: 2}
	)


## Les longs touchent là où les courts ne portent pas.
func test_long_guns_outrange_short_ones() -> void:
	var ship: Ship = _bare(FRENCH_ID, ShipClass.FRIGATE, SEA)
	ship.guns = {GunType.HEAVY_CANNON: 15}
	assert_float(_balance.broadside_chance(ship, 50.0)).is_equal(0.0)
	var close: float = _balance.attack_distance_of(ship)
	ship.guns = {GunType.GREAT_CULVERIN: 15}
	assert_float(_balance.broadside_chance(ship, 50.0)).is_equal_approx(0.5, 0.001)
	assert_float(_balance.attack_distance_of(ship)).is_greater(close * 2.0)


## Chaque boulet de pierrier trouble l'équipage visé quelques secondes.
func test_swivel_guns_trouble_the_crew_they_hit() -> void:
	TestBalance.sure_shots(_balance)
	var target: Ship = _state.add_ship(FRENCH_ID, SEA, 0.0, ShipClass.GALLEON)
	var chance: float = _balance.hit_chance(target, GunType.HEAVY_CANNON, 10.0)
	target.guns.clear()
	var raider: Ship = _state.add_ship(PIRATE_ID, SEA + Vector2(0, 15), 0.0, ShipClass.FRIGATE)
	_simulation.advance(Simulation.STEP)
	assert_float(target.shaken).is_greater(0.3)
	assert_float(_balance.hit_chance(target, GunType.HEAVY_CANNON, 10.0)).is_less(chance * 0.7)
	assert_float(_seen(FRENCH_ID, target).shaken).is_equal_approx(target.shaken, 0.001)
	assert_float(_seen(PIRATE_ID, target).shaken).is_equal(0.0)
	_state.ships.erase(raider.id)
	_simulation.advance(_balance.max_shaken / _balance.crew_recovery + 0.1)
	assert_float(target.shaken).is_equal(0.0)


func test_a_troubled_crew_boards_more_slowly() -> void:
	var waits: Array[float] = []
	for trouble: float in [0.0, 0.5]:
		var prey: Ship = _bare(SPANISH_ID, ShipClass.FRIGATE, SEA)
		prey.hull = 10.0
		var raider: Ship = _bare(PIRATE_ID, ShipClass.FRIGATE, SEA + Vector2(5, 0))
		_balance.crew_recovery = 0.0
		raider.shaken = trouble
		_state.players[PIRATE_ID].max_ships = 9
		_simulation.submit(PIRATE_ID, BoardingSystem.board_order([raider.id], prey.id))
		var start: float = _state.time
		while prey.owner_id != PIRATE_ID and _state.time < start + 30.0:
			_simulation.advance(0.1)
		waits.append(_state.time - start)
		_state.ships.erase(prey.id)
		_state.ships.erase(raider.id)
	assert_float(waits[1]).is_equal_approx(waits[0] * 2.0, 0.3)


func _bare(
	player_id: int, ship_class: int = ShipClass.SMALL, place: Vector2 = Vector2.INF
) -> Ship:
	var ship: Ship = _state.add_ship(
		player_id, place if place != Vector2.INF else _port(player_id).position + Vector2(30, 0),
		0.0, ship_class
	)
	ship.guns.clear()
	if ship_class == ShipClass.SMALL:
		ship.shots.clear()
	return ship


func _forge(player_id: int, gun: int) -> String:
	return _simulation.submit(player_id, GunsmithSystem.forge_order(_port(player_id).id, gun))


func _mount(ship: Ship, gun: int, is_all: bool = false) -> String:
	return _simulation.submit(ship.owner_id, GunsmithSystem.mount_order(ship.id, gun, is_all))


func _unmount(ship: Ship, gun: int, is_all: bool = false) -> String:
	return _simulation.submit(ship.owner_id, GunsmithSystem.unmount_order(ship.id, gun, is_all))


func _port(player_id: int) -> Port:
	return _state.ports_of(player_id)[0]


func _view(player_id: int) -> PlayerView:
	return PlayerView.from_dict(_simulation.view_for(player_id).to_dict())


func _seen(player_id: int, ship: Ship) -> Ship:
	return _view(player_id).ships[ship.id]


func _seen_port(player_id: int) -> Port:
	return _view(player_id).ports[_port(player_id).id]
