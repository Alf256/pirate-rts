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


func test_a_captured_ship_takes_the_look_of_its_new_fleet() -> void:
	var ship: ShipNode = auto_free(
		(load("res://game/ships/ship_node.tscn") as PackedScene).instantiate()
	)
	add_child(ship)
	ship.set_faction(Faction.FRENCH)
	assert_str(_look(ship)).contains("ship_french")
	ship.set_faction(Faction.PIRATE)
	await await_idle_frame()
	assert_str(_look(ship)).contains("ship_pirate").not_contains("ship_french")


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


## Fichiers des formes affichées.
func _look(model: Node3D) -> String:
	var paths: Array[String] = []
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if part.mesh is ArrayMesh:
			paths.append(part.mesh.resource_path)
	return ",".join(paths)
