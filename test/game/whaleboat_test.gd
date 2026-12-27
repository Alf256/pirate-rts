extends GdUnitTestSuite
## La baleinière et la carcasse : gestes, harpon, chavirage et amarrage.


func test_the_oars_stop_when_it_rests() -> void:
	var boat: Whaleboat = _create_boat()
	var before: float = boat.gesture_of(0).b
	boat.advance(0.2)
	assert_float(boat.gesture_of(0).b).is_not_equal(before)
	boat.is_rowing = false
	before = boat.gesture_of(0).b
	boat.advance(0.2)
	assert_float(boat.gesture_of(0).b).is_equal(before)


func test_rowers_have_oars_on_both_sides() -> void:
	var boat: Whaleboat = _create_boat()
	var sides: Array[float] = []
	for index: int in Whaleboat.ROWERS.size():
		assert_int(roundi(boat.gesture_of(index).a)).is_equal(ShipCrew.Task.ROW)
		sides.append(boat.gesture_of(index).r)
	assert_array(sides).contains_exactly_in_any_order([1.0, 1.0, -1.0, -1.0])


func test_the_harpoon_flies_and_stays_in_the_whale() -> void:
	var boat: Whaleboat = _create_boat()
	boat.position = Vector3(10.0, 0.0, 5.0)
	boat.rotation.y = 0.7
	boat.aim()
	boat.advance(1.0)
	assert_bool(boat._harpoon.visible).is_false()
	boat.throw_at(Vector3(14.0, 0.4, 3.0))
	assert_bool(boat.has_struck()).is_false()
	boat.advance(0.4)
	assert_bool(boat._harpoon.visible).is_true()
	assert_float((boat.transform * boat._harpoon.position).y).is_greater(0.6)
	boat.advance(0.4)
	assert_bool(boat.has_struck()).is_true()
	assert_vector(boat.transform * boat._harpoon.position).is_equal_approx(
		Vector3(14.0, 0.4, 3.0), Vector3.ONE * 0.01
	)
	boat.follow(Vector3(18.0, 0.0, 3.0))
	boat.advance(0.1)
	assert_vector(boat.transform * boat._harpoon.position).is_equal_approx(
		Vector3(18.0, 0.0, 3.0), Vector3.ONE * 0.01
	)
	boat.let_go()
	boat.advance(0.1)
	assert_bool(boat._line.visible).is_false()


func test_a_capsized_boat_turns_over_and_its_men_swim() -> void:
	var boat: Whaleboat = _create_boat()
	boat.capsize()
	for _step: int in 40:
		boat.advance(0.05)
	assert_bool(boat.is_capsized()).is_true()
	assert_float(boat._hull.basis.y.normalized().y).is_less(-0.9)
	for index: int in Whaleboat.SWIMMERS.size():
		assert_int(roundi(boat.gesture_of(index).a)).is_equal(ShipCrew.Task.SWIM)
		assert_float(boat.place_of(index).origin.y).is_less(-1.0)


## Coque, bordage et chaloupes pendues du baleinier restent d'un côté, la baleine de l'autre.
func test_a_carcass_never_goes_through_the_hull() -> void:
	var beam: float = _hull_beam()
	for breed: int in WhaleBreed.ALL:
		for is_larboard: bool in [true, false]:
			var carcass: Carcass = auto_free(Carcass.moor(breed, is_larboard))
			assert_float(signf(carcass.position.z)).is_equal(-1.0 if is_larboard else 1.0)
			assert_float(absf(carcass.position.z) - carcass.girth()).is_greater(beam)
			assert_float(carcass.girth()).is_greater_equal(_trunk(breed) * WhaleLook.BUILDS[breed].z * carcass._size())


## Rien ne flotte au-dessus d'elle : son corps et ses deux amarres, rien d'autre.
func test_nothing_hangs_over_a_carcass() -> void:
	for breed: int in WhaleBreed.ALL:
		var carcass: Carcass = auto_free(Carcass.moor(breed, true))
		var others: Array[Node] = carcass.get_children().filter(
			func(part: Node) -> bool: return part != carcass._body
		)
		assert_array(others).has_size(2)
		for part: MeshInstance3D in others:
			assert_object(part.mesh).is_instanceof(CylinderMesh)


func test_a_carcass_shrinks_then_sinks() -> void:
	var carcass: Carcass = auto_free(Carcass.moor(WhaleBreed.SPERM, true))
	add_child(carcass)
	carcass.set_process(false)
	assert_float(_cut(carcass)).is_equal(0.0)
	carcass.show_left(0.5)
	for _step: int in 200:
		carcass.advance(0.05)
	assert_float(_cut(carcass)).is_equal_approx(0.5, 0.01)
	assert_bool(carcass.is_gone()).is_false()
	carcass.show_left(0.0)
	for _step: int in 300:
		carcass.advance(0.05)
	assert_bool(carcass.is_gone()).is_true()
	assert_float(carcass._body.position.y).is_less(-3.0)


func _create_boat() -> Whaleboat:
	var boat: Whaleboat = auto_free(Whaleboat.create(Faction.FRENCH))
	add_child(boat)
	boat.set_process(false)
	return boat


func _cut(carcass: Carcass) -> float:
	return carcass._material.get_shader_parameter(&"cut")


## Plus grande demi-largeur du baleinier jusqu'à la hauteur du dos d'une baleine.
func _hull_beam() -> float:
	var ship: Node3D = auto_free(ShipModels.create(ShipModels.Look.WHALER, Faction.FRENCH))
	var size: float = ModelScale.SHIP * ModelScale.SHIP_CLASSES[ShipClass.WHALER]
	var beam: float = 0.0
	for part: MeshInstance3D in ship.find_children("*", "MeshInstance3D", true, false):
		var place: Transform3D = part.transform
		var above: Node = part.get_parent()
		while above != ship:
			place = (above as Node3D).transform * place
			above = above.get_parent()
		for surface: int in part.mesh.get_surface_count():
			var points: PackedVector3Array = part.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			for point: Vector3 in points:
				var corner: Vector3 = place * point * size
				if corner.y < 1.6:
					beam = maxf(beam, absf(corner.z))
	return beam


## Demi-épaisseur du corps, qui tourne sur lui-même : nageoires et queue mises à part.
func _trunk(breed: int) -> float:
	var source: Node = auto_free(WhaleLook.MODELS[breed].instantiate())
	var found: MeshInstance3D = source.find_children("*", "MeshInstance3D", true, false)[0]
	var points: PackedVector3Array = found.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var most: float = 0.0
	for point: Vector3 in points:
		if point.x > -2.0 and point.x < 1.0 and absf(point.z) < 1.6 and point.y < 1.5:
			most = maxf(most, Vector2(point.y, point.z).length())
	return most
