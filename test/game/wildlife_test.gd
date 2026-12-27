extends GdUnitTestSuite
## Vérifie les animaux de la carte : où ils vivent, et qu'ils bougent.

const TIMES: Array[float] = [0.0, 3.0, 7.5, 12.0, 20.0, 41.0]

var _map: SeaMap
var _relief: MapDisplay
var _wildlife: Wildlife


func before() -> void:
	_map = CaribbeanMap.create()
	_relief = (load("res://game/map/map_display.tscn") as PackedScene).instantiate()
	add_child(_relief)
	_relief.show_map(_map)
	_wildlife = _create()


func after() -> void:
	_wildlife.free()
	_relief.free()


func test_every_furs_deposit_has_a_herd_that_moves_on_dry_land() -> void:
	var herds: Array[Node] = _groups(Herd)
	var deposits: Array[Deposit] = _map.deposits.filter(
		func(deposit: Deposit) -> bool: return deposit.goods == Goods.FURS
	)
	assert_int(herds.size()).is_equal(deposits.size())
	for herd: Herd in herds:
		assert_int(herd.multimesh.instance_count).is_equal(Balance.new().herd_size)
		for index: int in herd.multimesh.instance_count:
			var places: Array[Vector3] = []
			for time: float in TIMES:
				var place: Vector3 = herd.position + herd.pose(index, time).origin
				assert_bool(_map.is_land(Vector2(place.x, place.z))).is_true()
				if place not in places:
					places.append(place)
			assert_int(places.size()).is_greater(1)


func test_a_herd_shows_what_is_left_to_take_and_keeps_it_out_of_sight() -> void:
	var herd: Herd = _groups(Herd)[0]
	var deposit: int = _wildlife._herds.find_key(herd)
	var view := PlayerView.new()
	view.game_left = {deposit: 2}
	_wildlife.show_view(view)
	assert_int(herd.multimesh.visible_instance_count).is_equal(2)
	_wildlife.show_view(PlayerView.new())
	assert_int(herd.multimesh.visible_instance_count).is_equal(2)
	view.game_left = {deposit: Balance.new().herd_size}
	_wildlife.show_view(view)
	assert_int(herd.multimesh.visible_instance_count).is_equal(Balance.new().herd_size)


func test_deer_sheep_and_badgers_all_live_on_the_map() -> void:
	var meshes: Array[Mesh] = []
	for herd: Herd in _groups(Herd):
		if herd.multimesh.mesh not in meshes:
			meshes.append(herd.multimesh.mesh)
	assert_int(meshes.size()).is_equal(Herd.MODELS.size())


func test_dolphins_stay_offshore_and_come_up_for_air() -> void:
	assert_int(_groups(Pod).size()).is_equal(Wildlife.DOLPHIN_PODS)
	for pod: AnimalGroup in _groups(Pod):
		var highest: float = -INF
		var lowest: float = INF
		for second: int in 80:
			var place: Vector3 = pod.transform * pod.pose(0, second).origin
			assert_bool(_map.is_land(Vector2(place.x, place.z))).is_false()
			highest = maxf(highest, place.y)
			lowest = minf(lowest, place.y)
		assert_float(highest).is_greater(0.5)
		assert_float(lowest).is_less(-1.0)


func test_fish_leap_along_the_coasts_and_never_over_land() -> void:
	var shoals: Array[Node] = _groups(Shoal)
	assert_int(shoals.size()).is_greater(Wildlife.SHOALS / 2)
	for shoal: Shoal in shoals:
		var leaps: int = 0
		for step: int in 120:
			var at: float = step * 0.1
			for index: int in Shoal.SIZE:
				var place: Vector3 = shoal.transform * shoal.pose(index, at).origin
				leaps += int(place.y > 0.0)
				assert_bool(_map.is_land(Vector2(place.x, place.z))).is_false()
		assert_int(leaps).is_greater(Shoal.SIZE)


## Chaque éclaboussure est à l'endroit où l'animal perce la surface.
func test_water_splashes_where_an_animal_breaks_the_surface() -> void:
	for group: AnimalGroup in [_groups(Pod)[0], _groups(Shoal)[0]]:
		var seen: int = 0
		for step: int in 300:
			var at: float = step * 0.05
			for burst: SeaSpray.Burst in group.bursts(at):
				assert_float(burst.age).is_between(0.0, 1.0)
				if burst.age > 0.05:
					continue
				seen += 1
				var nearest: float = INF
				for index: int in group.multimesh.instance_count:
					var place: Vector3 = group.pose(index, at).origin
					nearest = minf(nearest, Vector3(
						place.x - burst.place.x, place.y, place.z - burst.place.y
					).length())
				assert_float(nearest).is_less(1.5)
		assert_int(seen).is_greater(3)


func test_gulls_fly_above_the_ships() -> void:
	var flocks: Array[Node] = _groups(Flock)
	assert_int(flocks.size()).is_greater(_map.islands.size())
	for flock: Flock in flocks:
		for time: float in TIMES:
			assert_float(flock.pose(0, time).origin.y).is_greater(12.0)


## Rien de la partie n'entre dans le calcul : un navire caché ne change rien.
func test_animals_depend_only_on_the_map_and_the_time() -> void:
	var fresh: Wildlife = auto_free(_create())
	var other: Wildlife = auto_free(_create())
	assert_int(other.get_child_count()).is_equal(fresh.get_child_count())
	for index: int in other.get_child_count():
		var first: AnimalGroup = fresh.get_child(index)
		var second: AnimalGroup = other.get_child(index)
		assert_vector(second.position).is_equal(first.position)
		for time: float in TIMES:
			assert_bool(second.pose(0, time) == first.pose(0, time)).is_true()


func test_sea_animals_have_skin_and_land_animals_have_fur() -> void:
	for animal: AnimalGroup in _groups(Pod) + _groups(Shoal):
		assert_float(_grain_of(animal)).is_equal(AnimalGroup.SKIN)
	for herd: AnimalGroup in _groups(Herd):
		assert_object((herd.material_override as ShaderMaterial).get_shader_parameter(&"detail_layer")).is_null()


func test_dolphins_and_fish_only_show_where_the_player_sees() -> void:
	for group: AnimalGroup in [_groups(Pod)[0], _groups(Shoal)[0]]:
		var middle: Vector2 = MapSpace.to_map(group.position)
		group.show_only_in(func(point: Vector2, _margin: float) -> bool: return point.x > middle.x)
		for time: float in TIMES:
			group._time = time
			group._show_animals()
			for index: int in group.multimesh.instance_count:
				var shown: Transform3D = group.multimesh.get_instance_transform(index)
				var is_seen: bool = group.pose(index, time).origin.x > 0.0
				assert_bool(shown.basis.x.length() > 0.5).is_equal(is_seen)
			var bursts: Array[SeaSpray.Burst] = group.bursts(time)
			assert_int(group._spray.multimesh.visible_instance_count).is_equal(bursts.filter(
				func(burst: SeaSpray.Burst) -> bool: return burst.place.x > 0.0
			).size())
		group.show_only_in(Callable())


func _grain_of(animal: AnimalGroup) -> float:
	return (animal.material_override as ShaderMaterial).get_shader_parameter(&"detail_layer")


func _create() -> Wildlife:
	var wildlife := Wildlife.new()
	add_child(wildlife)
	wildlife.show_wildlife(_map, _relief.ground_height, _relief.felled)
	return wildlife


func _groups(type: Script) -> Array[Node]:
	return _wildlife.get_children().filter(
		func(group: Node) -> bool: return group.get_script() == type
	)
