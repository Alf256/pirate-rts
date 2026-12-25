extends GdUnitTestSuite
## Vérifie l'apparence des navires et des ports.


func test_every_faction_has_its_own_ship_and_port() -> void:
	for scenes: Dictionary[int, PackedScene] in [FactionModels.SHIPS, FactionModels.PORTS]:
		var looks: Array[String] = []
		for faction: int in [Faction.ENGLISH, Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]:
			var model: Node3D = auto_free(FactionModels.create(scenes[faction]))
			var look: String = _look(model)
			assert_str(look).is_not_empty()
			assert_array(looks).not_contains([look])
			looks.append(look)


func test_a_captured_ship_keeps_its_hull_under_a_pirate_flag() -> void:
	var ship: ShipNode = auto_free(
		(load("res://game/ships/ship_node.tscn") as PackedScene).instantiate()
	)
	add_child(ship)
	ship.set_look(ShipType.FRIGATE, Faction.FRENCH)
	assert_str(_look(ship)).contains("ship_french")
	ship.set_look(ShipType.FRIGATE, Faction.PIRATE)
	await await_idle_frame()
	assert_str(_look(ship)).contains("ship_frigate_pirate").not_contains("ship_french")


## Sans zoomer, la hauteur et la largeur suffisent à les distinguer.
func test_each_ship_type_has_its_own_silhouette() -> void:
	var boxes: Dictionary[int, AABB] = {}
	for faction: int in [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]:
		var model: Node3D = auto_free(FactionModels.create(FactionModels.SHIPS[faction]))
		var box := AABB()
		for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			box = box.merge(part.mesh.get_aabb())
		boxes[faction] = box
	for smaller: int in [Faction.FRENCH, Faction.PIRATE]:
		assert_float(boxes[Faction.SPANISH].size.y).is_greater(boxes[smaller].size.y * 1.05)
		assert_float(boxes[Faction.SPANISH].size.z).is_greater(boxes[smaller].size.z * 1.3)
	assert_float(boxes[Faction.PIRATE].size.y).is_greater(boxes[Faction.FRENCH].size.y * 1.05)


func test_reinforced_sails_are_seen_on_every_ship_and_survive_a_capture() -> void:
	var ship: ShipNode = auto_free(
		(load("res://game/ships/ship_node.tscn") as PackedScene).instantiate()
	)
	add_child(ship)
	for type: int in ShipType.ALL:
		for faction: int in [Faction.FRENCH, Faction.PIRATE]:
			if type != ShipType.of_faction(faction) and faction != Faction.PIRATE:
				continue
			ship.set_look(type, faction)
			var jib: MeshInstance3D = ship._fittings.get_node("Jib")
			ship.show_modules([])
			assert_bool(jib.is_visible_in_tree()).is_false()
			ship.show_modules([ShipModule.REINFORCED_SAILS])
			assert_bool(jib.is_visible_in_tree()).is_true()


func test_the_pier_points_to_the_sea() -> void:
	var map := SeaMap.open_sea()
	map.islands = [PackedVector2Array([
		Vector2(-80, -80), Vector2(0, -80), Vector2(0, 80), Vector2(-80, 80),
	])]
	var state := Simulation.new(MatchConfig.create(
		[Faction.FRENCH], [Vector2(40, 0)], 1000, map, [Vector2.ZERO]
	))
	var ports: PortDisplay = auto_free(PortDisplay.new())
	add_child(ports)
	ports.setup(map, func(_point: Vector2) -> float: return 1.0)
	ports.show_view(state.view_for(1))
	var body: Node3D = ports.node_for(2).get_node("Body")
	assert_float(body.global_basis.x.normalized().dot(Vector3.RIGHT)).is_greater(0.99)


## Une matière oubliée s'afficherait en blanc.
func test_every_part_of_a_port_or_building_has_a_shared_material() -> void:
	var scenes: Array = FactionModels.PORTS.values() + [
		FactionModels.PORT_SITE, FactionModels.BUILDING_SITE,
	]
	for models: Dictionary in FactionModels.BUILDINGS.values():
		scenes.append_array(models.values())
	for houses: Array in FactionModels.HOUSES.values():
		scenes.append_array(houses)
	for scene: PackedScene in scenes:
		var model: Node3D = auto_free(FactionModels.create(scene))
		for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			assert_object(part.material_override).override_failure_message(
				"%s : pas de matière pour %s" % [scene.resource_path, part.name]
			).is_not_null()


func test_each_fort_has_its_own_stone_and_pirates_keep_their_wood() -> void:
	var stones: Dictionary[Material, bool] = {}
	for faction: int in FactionModels.PORTS:
		var model: Node3D = auto_free(FactionModels.create(FactionModels.PORTS[faction]))
		var forts: Array[Node] = model.find_children("fort_*", "MeshInstance3D", true, false)
		assert_int(forts.size()).is_equal(0 if faction == Faction.PIRATE else 1)
		for fort: MeshInstance3D in forts:
			stones[fort.material_override] = true
	assert_int(stones.size()).is_equal(3)


## Fichiers des formes affichées.
func _look(model: Node3D) -> String:
	var paths: Array[String] = []
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if part.mesh is ArrayMesh:
			paths.append(part.mesh.resource_path)
	return ",".join(paths)
