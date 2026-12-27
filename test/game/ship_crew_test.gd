extends GdUnitTestSuite
## L'équipage à bord : toujours occupé, toujours sur le pont, et aux canons du bon côté.

const STEP: float = 0.1
const GUN_POSTS: Array[ShipDeck.Post] = [
	ShipDeck.Post.LARBOARD_GUN, ShipDeck.Post.STARBOARD_GUN,
]
## Servants d'un bord. Un petit navire a peu de canons sur le pont, un baleinier aucun.
const GUNNERS: Dictionary[int, int] = {
	ShipModels.Look.WHALER: 0,
	ShipModels.Look.SCHOONER: 2,
	ShipModels.Look.PATACHE: 2,
	ShipModels.Look.XEBEC: 1,
	ShipModels.Look.AVISO: 2,
}


func test_every_ship_gives_its_crew_a_deck_and_every_kind_of_post() -> void:
	for look: ShipModels.Look in ShipModels.SCENES:
		var crew: ShipCrew = _crew_of(look)
		var deck: ShipDeck = ShipDeck.of(crew.get_parent() as Node3D)
		assert_int(deck.size()).is_greater(60)
		# Des gabiers sur les basses vergues, là où il y en a.
		assert_int(deck.yards.size() % 2).is_equal(0)
		for post: ShipDeck.Post in ShipDeck.POST_NAMES.values():
			if look == ShipModels.Look.WHALER and post in GUN_POSTS:
				continue
			var count: int = 0
			for point: int in deck.size():
				count = maxi(count, deck.stations(post, point).size())
			assert_int(count).is_greater(0)


func test_no_sailor_stays_idle_or_leaves_the_deck() -> void:
	for look: ShipModels.Look in ShipModels.SCENES:
		var crew: ShipCrew = _crew_of(look)
		var deck: ShipDeck = ShipDeck.of(crew.get_parent() as Node3D)
		var idle: Dictionary[ShipCrew.Sailor, float] = {}
		var phases: Dictionary[ShipCrew.Sailor, float] = {}
		for duty: ShipCrew.Duty in ShipCrew.Duty.values():
			crew.show_duty(duty)
			for step: int in 300:
				crew.advance(STEP)
				for sailor: ShipCrew.Sailor in crew.sailors():
					var is_still: bool = sailor.walk + sailor.work < 0.5 or phases.get(sailor) == sailor.phase
					idle[sailor] = idle.get(sailor, 0.0) + STEP if is_still else 0.0
					phases[sailor] = sailor.phase
					assert_float(idle[sailor]).is_less(2.0)
					if sailor.yard < 0:
						assert_float(deck.distance_to(sailor.place)).is_less(0.02)


func test_sailors_change_places_and_tasks() -> void:
	# Leurs tâches se tirent au sort : toujours les mêmes ici.
	seed(1)
	var crew: ShipCrew = _crew_of(ShipModels.Look.FRIGATE)
	var tasks: Dictionary[ShipCrew.Sailor, Dictionary] = {}
	var places: Dictionary[ShipCrew.Sailor, Vector3] = {}
	var walked: Dictionary[ShipCrew.Sailor, float] = {}
	for step: int in 900:
		crew.advance(STEP)
		for sailor: ShipCrew.Sailor in crew.sailors():
			tasks.get_or_add(sailor, {})[sailor.task] = true
			walked[sailor] = maxf(
				walked.get(sailor, 0.0),
				sailor.place.distance_to(places.get_or_add(sailor, sailor.place))
			)
	for sailor: ShipCrew.Sailor in crew.sailors():
		assert_float(walked[sailor]).is_greater(0.3)
		if sailor.yard < 0:
			assert_int(tasks[sailor].size()).is_greater(1)


func test_the_gun_crews_stand_on_the_firing_side() -> void:
	for look: ShipModels.Look in ShipModels.SCENES:
		for is_larboard: bool in [true, false]:
			var crew: ShipCrew = _crew_of(look)
			crew.show_duty(ShipCrew.Duty.FIGHT, is_larboard)
			for step: int in 120:
				crew.advance(STEP)
			var count: int = 0
			for sailor: ShipCrew.Sailor in crew.sailors():
				if sailor.task != ShipCrew.Task.RAM:
					continue
				count += 1
				assert_bool(sailor.place.z < 0.0).is_equal(is_larboard)
			assert_int(count).is_greater_equal(GUNNERS.get(look, 4))


func test_a_broadside_sends_the_crew_to_the_guns_then_back_to_work() -> void:
	var ship := Ship.new()
	ship.position = Vector2.ZERO
	ship.type = ShipType.GALLEON
	var node: ShipNode = auto_free((load("res://game/ships/ship_node.tscn") as PackedScene).instantiate())
	add_child(node)
	node.add_sample(0.0, ship)
	node.set_look(ShipType.GALLEON, Faction.SPANISH)
	node.show_at(0.0)
	assert_int(node.crew().duty()).is_equal(ShipCrew.Duty.RESTING)
	node.show_broadside(ship.larboard(), 3)
	assert_int(node.crew().duty()).is_equal(ShipCrew.Duty.FIGHT)
	assert_bool(node.crew().is_larboard()).is_true()
	node.show_broadside(-ship.larboard(), 3)
	assert_bool(node.crew().is_larboard()).is_false()
	node.show_at(1.0)
	assert_int(node.crew().duty()).is_equal(ShipCrew.Duty.FIGHT)
	node.show_at(1.0 + ShipNode.CREW_FIGHT)
	assert_int(node.crew().duty()).is_equal(ShipCrew.Duty.RESTING)


func test_lanterns_hang_on_both_sides() -> void:
	for look: ShipModels.Look in ShipModels.SCENES:
		var model: Node3D = _crew_of(look).get_parent()
		var sides: Dictionary[bool, int] = {true: 0, false: 0}
		for lantern: Node3D in model.find_children("lantern_*", "Node3D", true, false):
			if absf(lantern.position.z) > 0.3:
				sides[lantern.position.z < 0.0] += 1
		assert_int(sides[true]).is_greater_equal(2)
		assert_int(sides[false]).is_greater_equal(2)


## Une lanterne se voit si la coque ne la cache pas à la caméra.
func test_a_lantern_shows_from_all_eight_directions() -> void:
	var to_camera: Vector3 = Vector3(1.0, sqrt(2.0) * Relief.SIGHT_SLOPE, 1.0).normalized()
	for look: ShipModels.Look in ShipModels.SCENES:
		var model: Node3D = _crew_of(look).get_parent()
		var hull: TriangleMesh = _hull_of(model)
		for direction: int in 8:
			var sight: Vector3 = to_camera.rotated(Vector3.UP, direction * PI / 4.0)
			var seen: int = 0
			for lantern: Node3D in model.find_children("lantern_*", "Node3D", true, false):
				seen += int(hull.intersect_ray(lantern.position + sight * 0.25, sight).is_empty())
			assert_int(seen).is_greater_equal(2)


func _hull_of(model: Node3D) -> TriangleMesh:
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if ShipModels.HULLS.has(part.name):
			return part.mesh.generate_triangle_mesh()
	return null


func _crew_of(look: ShipModels.Look) -> ShipCrew:
	var model: Node3D = auto_free(ShipModels.create(look, Faction.PIRATE))
	add_child(model)
	var crew: ShipCrew = ShipCrew.board(model, Faction.PIRATE, ShipModels.CREW[look])
	crew.set_process(false)
	return crew
