extends GdUnitTestSuite
## Vérifie l'enceinte d'un port devenu Fort sur chaque côte de la vraie carte, avec ou sans ailes.

const CAMPS: Array[int] = [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]
## Du bout de la route à la porte qui la reçoit, en mètres des maquettes.
const TO_THE_GATE: float = 4.0

var _map: SeaMap = CaribbeanMap.create()


func test_walls_close_both_sides_of_every_port() -> void:
	for port: Vector2 in _map.all_ports():
		var plan: PortPlan = _map.port_plan(port)
		for wings: Array[PortWing] in _choices(plan):
			var lines: Array[PackedVector2Array] = FortWalls.lines_of(plan, wings)
			assert_int(lines.size()).is_equal(2)
			for line: PackedVector2Array in lines:
				# Du bord de l'eau aux bastions, sans trou.
				var keep: Vector2 = FortWalls.keep_of(plan)
				var end: Vector2 = line[-1] - keep
				assert_float(maxf(absf(end.x), absf(end.y))).override_failure_message(
					"%s : le mur s'arrête en %s, loin du donjon" % [port, line[-1]]
				).is_less(PortOutline.KEEP + 1.0)


func test_walls_never_stand_on_a_wing() -> void:
	for port: Vector2 in _map.all_ports():
		var plan: PortPlan = _map.port_plan(port)
		for wings: Array[PortWing] in _choices(plan):
			for piece: Array in FortWalls.pieces_of(plan, wings):
				if piece[0] != &"wall":
					continue
				var origin: Vector3 = (piece[1] as Transform3D) * Vector3(0.6, 0.0, 0.0)
				# Le dernier pan entre dans le bastion, au-dessus du coin du quai.
				var keep: Vector2 = FortWalls.keep_of(plan)
				if absf(origin.z - keep.y) < PortOutline.KEEP + 1.5 and absf(origin.x - keep.x) < PortOutline.KEEP:
					continue
				for wing: PortWing in wings:
					assert_bool(Geometry2D.is_point_in_polygon(
						Vector2(origin.x, origin.z), PortOutline.outline_of(wing)
					)).override_failure_message("%s : un mur traverse le quai en %s" % [port, origin]).is_false()


func test_a_road_reaches_a_gate_and_not_a_wall() -> void:
	for port: Vector2 in _map.all_ports():
		var plan: PortPlan = _map.port_plan(port)
		for wings: Array[PortWing] in _choices(plan):
			var gates: PackedVector2Array = []
			for piece: Array in FortWalls.pieces_of(plan, wings):
				if piece[0] == &"gate":
					var place: Vector3 = (piece[1] as Transform3D).origin
					gates.append(Vector2(place.x, place.z))
			for wing: PortWing in wings:
				for door: Doorway in wing.doors():
					var end: Vector2 = FortWalls.into_port(plan, door.place)
					var nearest: float = INF
					for gate: Vector2 in gates:
						nearest = minf(nearest, gate.distance_to(end))
					assert_float(nearest).override_failure_message(
						"%s : pas de porte devant la route, à %.1f m" % [port, nearest]
					).is_less(TO_THE_GATE)


func test_each_level_adds_to_the_walls() -> void:
	var plan: PortPlan = _map.port_plan(_map.port_sites[0])
	for camp: int in CAMPS:
		var before: int = 0
		for level: int in range(1, Balance.MAX_LEVEL + 1):
			var walls: MeshInstance3D = auto_free(
				FortWalls.create(plan, _choices(plan)[-1], camp, level, 0.0)
			)
			var points: int = 0
			for surface: int in walls.mesh.get_surface_count():
				points += (walls.mesh as ArrayMesh).surface_get_array_len(surface)
			assert_int(points).is_greater(before)
			before = points


func test_the_walls_rise_with_the_work_and_follow_a_new_wing() -> void:
	var port: Vector2 = _map.port_sites[0]
	var plan: PortPlan = _map.port_plan(port)
	var node: PortNode = auto_free(preload("res://game/ports/port_node.tscn").instantiate())
	add_child(node)
	node.set_faction(Faction.FRENCH)
	node.face(_map.seaward(port), func(_place: Vector2) -> float: return 1.0)
	node.show_walls(plan)
	assert_object(_walls_of(node)).is_null()
	node.add_worksite(1, Building.FORT, plan.citadel(), 0.0)
	node.show_worksite(1, 0.1)
	node.show_walls(plan)
	assert_object(_walls_of(node)).is_null()
	node.show_worksite(1, 0.6)
	node.show_walls(plan)
	var low: float = _walls_of(node).mesh.get_aabb().end.y
	node.keep_worksites([])
	node.add_building(Building.FORT, plan.citadel(), 0.0)
	node.show_walls(plan)
	var alone: AABB = _walls_of(node).mesh.get_aabb()
	assert_float(alone.end.y).is_greater(low)
	var wing: PortWing = plan.wings[Building.WAREHOUSE]
	node.add_building(Building.WAREHOUSE, wing.heart(), 0.0, wing)
	node.show_walls(plan)
	assert_float(_walls_of(node).mesh.get_aabb().size.z).is_greater(alone.size.z + 5.0)


func _walls_of(node: PortNode) -> MeshInstance3D:
	for child: Node in node.get_children():
		if child is MeshInstance3D and child.name.begins_with("Walls") and not child.is_queued_for_deletion():
			return child
	return null


## Aucune aile, une seule, puis les deux.
func _choices(plan: PortPlan) -> Array[Array]:
	var choices: Array[Array] = []
	for kinds: Array in [[], [Building.WAREHOUSE], [Building.SHIPYARD], [Building.WAREHOUSE, Building.SHIPYARD]]:
		var wings: Array[PortWing] = []
		for kind: int in kinds:
			wings.append(plan.wings[kind])
		choices.append(wings)
	return choices
