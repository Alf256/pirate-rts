extends GdUnitTestSuite
## Vérifie les animaux de la carte : où ils vivent, et qu'ils bougent.

const TIMES: Array[float] = [0.0, 3.0, 7.5, 12.0, 20.0, 41.0]

var _map: SeaMap
var _relief: MapDisplay
var _wildlife: Wildlife


func before_test() -> void:
	_map = CaribbeanMap.create()
	_relief = auto_free((load("res://game/map/map_display.tscn") as PackedScene).instantiate())
	add_child(_relief)
	_relief.show_map(_map)
	_wildlife = _create()


func test_every_furs_deposit_has_a_herd_that_moves_on_dry_land() -> void:
	var herds: Array[Node] = _groups(Herd)
	var deposits: Array[Deposit] = _map.deposits.filter(
		func(deposit: Deposit) -> bool: return deposit.goods == Goods.FURS
	)
	assert_int(herds.size()).is_equal(deposits.size())
	for herd: Herd in herds:
		assert_int(herd.multimesh.instance_count).is_greater(2)
		for index: int in herd.multimesh.instance_count:
			var places: Array[Vector3] = []
			for time: float in TIMES:
				var place: Vector3 = herd.position + herd.pose(index, time).origin
				assert_bool(_map.is_land(Vector2(place.x, place.z))).is_true()
				if place not in places:
					places.append(place)
			assert_int(places.size()).is_greater(1)


func test_deer_sheep_and_badgers_all_live_on_the_map() -> void:
	var meshes: Array[Mesh] = []
	for herd: Herd in _groups(Herd):
		if herd.multimesh.mesh not in meshes:
			meshes.append(herd.multimesh.mesh)
	assert_int(meshes.size()).is_equal(Herd.MODELS.size())


func test_whales_and_dolphins_stay_offshore_and_come_up_for_air() -> void:
	var pods: Array[Node] = _groups(Pod)
	assert_int(pods.size()).is_equal(Wildlife.WHALES + Wildlife.DOLPHIN_PODS)
	for pod: Pod in pods:
		var highest: float = -INF
		var lowest: float = INF
		for second: int in 80:
			var place: Vector3 = pod.position + pod.pose(0, second).origin
			assert_bool(_map.is_land(Vector2(place.x, place.z))).is_false()
			highest = maxf(highest, place.y)
			lowest = minf(lowest, place.y)
		assert_float(highest).is_greater(-1.0)
		assert_float(lowest).is_less(-2.0)


func test_gulls_fly_above_the_ships() -> void:
	var flocks: Array[Node] = _groups(Flock)
	assert_int(flocks.size()).is_greater(_map.islands.size())
	for flock: Flock in flocks:
		for time: float in TIMES:
			assert_float(flock.pose(0, time).origin.y).is_greater(12.0)


## Rien de la partie n'entre dans le calcul : un navire caché ne change rien.
func test_animals_depend_only_on_the_map_and_the_time() -> void:
	var other: Wildlife = _create()
	assert_int(other.get_child_count()).is_equal(_wildlife.get_child_count())
	for index: int in other.get_child_count():
		var first: AnimalGroup = _wildlife.get_child(index)
		var second: AnimalGroup = other.get_child(index)
		assert_vector(second.position).is_equal(first.position)
		for time: float in TIMES:
			assert_bool(second.pose(0, time) == first.pose(0, time)).is_true()


func _create() -> Wildlife:
	var wildlife: Wildlife = auto_free(Wildlife.new())
	add_child(wildlife)
	wildlife.show_wildlife(_map, _relief.ground_height)
	return wildlife


func _groups(type: Script) -> Array[Node]:
	return _wildlife.get_children().filter(
		func(group: Node) -> bool: return group.get_script() == type
	)
