extends GdUnitTestSuite
## Un port vu de près est habité : c'est un décor, sans effet sur la partie.

const PORT: PackedScene = preload("res://game/ports/port_node.tscn")

var _camera: Camera3D
var _port: PortNode


func before_test() -> void:
	var viewport: SubViewport = auto_free(SubViewport.new())
	_camera = Camera3D.new()
	_camera.size = 10.0
	viewport.add_child(_camera)
	add_child(viewport)
	_port = PORT.instantiate()
	viewport.add_child(_port)


func test_every_port_has_smoking_chimneys_a_guard_and_a_fisher() -> void:
	for faction: int in FactionModels.PORTS:
		var port: PortNode = PORT.instantiate()
		_camera.get_parent().add_child(port)
		port.set_faction(faction)
		assert_array(_smokes(port)).is_not_empty()
		for role: String in ["guard", "fisher", "merchant", "docker", "woman"]:
			assert_object(_figure(port, role)).override_failure_message(
				"Pas de %s dans le port %d" % [role, faction]
			).is_not_null()


func test_dockers_walk_loaded_to_the_barn_and_come_back_empty() -> void:
	_port.set_faction(Faction.FRENCH)
	var life: TownLife = _lives()[0]
	var docker: MeshInstance3D = _figure(_port, "docker")
	var carried: Dictionary[float, bool] = {}
	var farthest: float = 0.0
	var start: Vector3 = docker.position
	for step: int in 400:
		life._process(0.1)
		carried[docker.get_instance_shader_parameter(&"carry")] = true
		farthest = maxf(farthest, docker.position.distance_to(start))
	assert_array(carried.keys()).contains_exactly_in_any_order([0.0, 1.0])
	assert_float(farthest).is_greater(5.0)


func test_a_built_house_brings_its_own_life() -> void:
	_port.set_faction(Faction.ENGLISH)
	var before: int = _smokes(_port).size()
	_port.face(Vector2.RIGHT, func(_place: Vector2) -> float: return 0.0)
	_port.add_building(Building.DISTILLERY, Vector2(12, 0), 0.0)
	assert_int(_smokes(_port).size()).is_greater(before)


func test_a_farmhouse_has_its_hens_and_its_gardener() -> void:
	var house: FarmhouseNode = auto_free(FarmhouseNode.new())
	add_child(house)
	house.show_house(Faction.FRENCH, 2, Goods.FOOD)
	assert_object(_figure(house, "hen")).is_not_null()
	assert_object(_figure(house, "gardener")).is_not_null()


func test_town_life_rests_when_seen_from_far_away() -> void:
	_port.set_faction(Faction.PIRATE)
	var life: TownLife = _lives()[0]
	life._process(0.0)
	assert_bool(life.visible).is_true()
	_camera.size = TownLife.FARTHEST_ZOOM * 2.0
	life._process(0.0)
	assert_bool(life.visible).is_false()


func _lives() -> Array[Node]:
	return _port.find_children("*", "TownLife", true, false)


func _smokes(port: PortNode) -> Array[Node]:
	return port.find_children("*", "CPUParticles3D", true, false)


func _figure(place: Node3D, role: String) -> MeshInstance3D:
	var found: Array[Node] = place.find_children(role + "*", "MeshInstance3D", true, false)
	return null if found.is_empty() else found[0]
