extends GdUnitTestSuite
## Vérifie les aras : où ils se posent, et ce qui les fait s'envoler.

## Loin après le début, pour ne pas dépendre de l'heure du test.
const START: float = 10000.0

var _map: SeaMap
var _relief: MapDisplay
var _wildlife: Wildlife


func before() -> void:
	_map = CaribbeanMap.create()
	_relief = (load("res://game/map/map_display.tscn") as PackedScene).instantiate()
	add_child(_relief)
	_relief.show_map(_map)


func before_test() -> void:
	_relief.felled.clear()
	_wildlife = auto_free(Wildlife.new())
	add_child(_wildlife)
	_wildlife.show_wildlife(_map, _relief.ground_height, _relief.felled)


func after() -> void:
	_relief.free()


func test_every_island_and_every_port_has_its_parrots() -> void:
	var islands: Dictionary[int, int] = {}
	var places: PackedVector2Array = []
	for flock: Parrots in _flocks():
		assert_int(flock.size()).is_between(Parrots.FEWEST, Parrots.MOST)
		for index: int in flock.size():
			var place: Vector2 = _map.forest().position_of(flock.perch(index, 0.0))
			places.append(place)
			for island: int in _map.islands.size():
				if SeaMap.is_inside(place, _map.islands[island]):
					islands[island] = islands.get(island, 0) + 1
	assert_int(islands.size()).is_equal(_map.islands.size())
	for island: int in islands:
		assert_int(islands[island]).is_greater_equal(Wildlife.PARROTS_PER_ISLAND * Parrots.FEWEST)
	for port: Vector2 in _map.all_ports():
		var nearest: float = INF
		for place: Vector2 in places:
			nearest = minf(nearest, place.distance_to(port))
		assert_float(nearest).is_less(45.0)


func test_no_mountain_hides_a_perched_parrot() -> void:
	for flock: Parrots in _flocks():
		for index: int in flock.size():
			assert_bool(Parrots.is_in_sight(
				flock.position + flock.pose(index, 0.0).origin, _relief.ground_height
			)).is_true()


func test_a_parrot_sits_on_top_of_its_tree_with_its_wings_folded() -> void:
	for flock: Parrots in _flocks().slice(0, 20):
		for index: int in flock.size():
			var tree: Vector3 = _map.forest().place_of(flock.perch(index, 0.0)).origin
			var bird: Vector3 = flock.position + flock.pose(index, 0.0).origin
			assert_float(bird.y - tree.y).is_between(1.5, 9.0)
			assert_float(Vector2(bird.x - tree.x, bird.z - tree.z).length()).is_less(4.0)
			assert_float(flock.pace(index, 0.0)).is_equal(0.0)


func test_a_felled_tree_sends_away_those_who_sat_on_it_and_only_them() -> void:
	var flock: Parrots = _flocks()[0]
	var tree: int = flock.perch(0, START)
	_fell(PackedInt32Array([tree]))
	flock.lose_trees([tree], START)
	assert_bool(flock.is_flying(0, START + 1.0)).is_true()
	for index: int in range(1, flock.size()):
		assert_bool(flock.is_flying(index, START + 1.0)).is_false()
	var landed: int = flock.perch(0, START + 200.0)
	assert_int(landed).is_not_equal(tree)
	assert_int(landed).is_not_equal(Forest.NO_TREE)


## L'événement vient de l'hôte, qui ne l'envoie qu'à ceux qui voient l'arbre tomber.
func test_the_event_of_a_felled_tree_makes_them_fly() -> void:
	var flock: Parrots = _flocks()[0]
	var tree: int = flock.perch(0, Parrots.now())
	_fell([tree])
	_wildlife.show_event(MatchEvent.create(
		WoodcuttingSystem.FELLED, {WoodcuttingSystem.TREES: PackedInt32Array([tree])}
	))
	assert_bool(flock.is_flying(0, Parrots.now() + 1.0)).is_true()


func test_a_flight_clears_the_ground_and_never_jumps() -> void:
	for flock: Parrots in _flocks().slice(0, 12):
		flock.live(START)
		flock.scare(_map.forest().position_of(flock.perch(0, START)), 1.0, START)
		var before: Vector3 = flock.position + flock.pose(0, START).origin
		for step: int in range(1, 400):
			var at: float = START + step * 0.1
			var place: Vector3 = flock.position + flock.pose(0, at).origin
			assert_float(place.distance_to(before)).is_less(4.0)
			assert_float(place.y).is_greater(_relief.ground_height(Vector2(place.x, place.z)))
			before = place


func test_soldiers_in_sight_scare_them() -> void:
	var flock: Parrots = _flocks()[0]
	var view := PlayerView.new()
	_wildlife.show_view(view)
	assert_bool(flock.is_flying(0, Parrots.now() + 1.0)).is_false()
	var unit := Soldiers.new()
	unit.position = _map.forest().position_of(flock.perch(0, Parrots.now()))
	view.soldiers[1] = unit
	unit.ship_id = 4
	_wildlife.show_view(view)
	assert_bool(flock.is_flying(0, Parrots.now() + 1.0)).is_false()
	unit.ship_id = 0
	_wildlife.show_view(view)
	assert_bool(flock.is_flying(0, Parrots.now() + 1.0)).is_true()


## Un ennemi dans le brouillard passe sous les aras : le joueur ne doit rien remarquer.
func test_hidden_soldiers_never_make_them_fly() -> void:
	var flock: Parrots = _flocks()[0]
	var state := Match.new(Balance.new(), 1000, _map)
	state.add_player(1, Faction.FRENCH)
	state.add_player(2, Faction.SPANISH)
	var unit := Soldiers.new()
	unit.id = 1
	unit.owner_id = 2
	unit.count = 6
	unit.position = _map.forest().position_of(flock.perch(0, Parrots.now()))
	state.soldiers[1] = unit
	_wildlife.show_view(PlayerView.capture(state, 1))
	for index: int in flock.size():
		assert_bool(flock.is_flying(index, Parrots.now() + 1.0)).is_false()


func test_without_a_standing_tree_they_circle_until_the_forest_is_back() -> void:
	var flock: Parrots = _flocks()[0]
	for tree: int in flock._trees:
		_relief.felled[tree] = true
	flock.lose_trees(flock._trees, START)
	for second: int in range(2, 60):
		flock.live(START + second)
		assert_bool(flock.is_flying(0, START + second)).is_true()
		assert_float(flock.pace(0, START + second)).is_greater(0.0)
	_relief.felled.clear()
	var has_landed: bool = false
	for second: int in range(60, 140):
		flock.live(START + second)
		has_landed = has_landed or flock.perch(0, START + second) != Forest.NO_TREE
	assert_bool(has_landed).is_true()


func test_a_flock_moves_from_time_to_time_but_not_when_it_comes_into_view() -> void:
	var flock: Parrots = _flocks()[0]
	flock.live(START)
	assert_bool(flock.is_flying(0, START + 1.0)).is_false()
	var moves: int = 0
	var tree: int = flock.perch(0, START)
	for step: int in 1800:
		flock.live(START + step * 0.2)
		var now: int = flock.perch(0, START + step * 0.2)
		if now != Forest.NO_TREE and now != tree:
			moves += 1
			tree = now
	assert_int(moves).is_between(4, 26)


func test_the_mascot_of_the_pirates_leaves_its_perch_and_comes_back() -> void:
	var ship: Node3D = auto_free(Node3D.new())
	var mascot: Mascot = Mascot.perch_on(ship, Vector3(0.0, 10.0, 0.0), 0.5, 0)
	var farthest: float = 0.0
	var resting: int = 0
	for step: int in int(Mascot.PERIOD * 2.0):
		var away: float = mascot.pose(0, step * 0.5).origin.length()
		farthest = maxf(farthest, away)
		resting += int(mascot.pace(0, step * 0.5) == 0.0)
	assert_float(farthest).is_greater(Mascot.RADIUS)
	assert_int(resting).is_greater(int(Mascot.PERIOD))


func _fell(trees: PackedInt32Array) -> void:
	for tree: int in trees:
		_relief.felled[tree] = true


func _flocks() -> Array[Node]:
	return _wildlife.get_children().filter(func(group: Node) -> bool: return group is Parrots)
