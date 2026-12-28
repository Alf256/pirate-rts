extends GdUnitTestSuite
## Vérifie le sol des ailes du port, sur chaque côte de la vraie carte.

const CAMPS: Array[int] = [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]
## Coin le plus pointu et bord le plus court, en mètres des maquettes.
const SHARPEST: float = deg_to_rad(65.0)
const SHORTEST: float = 0.25

var _map: SeaMap = CaribbeanMap.create()


func test_the_floor_has_a_clean_edge_on_every_coast() -> void:
	for wing: PortWing in _wings():
		var outline: PackedVector2Array = PortOutline.outline_of(wing)
		assert_int(outline.size()).is_greater(4)
		for index: int in outline.size():
			var before: Vector2 = outline[index - 1] - outline[index]
			var after: Vector2 = outline[(index + 1) % outline.size()] - outline[index]
			assert_float(absf(before.angle_to(after))).override_failure_message(
				"%s : pointe en %s" % [_title(wing), outline[index]]
			).is_greater(SHARPEST)
			assert_float(before.length()).override_failure_message(
				"%s : bord de %.2f m en %s" % [_title(wing), before.length(), outline[index]]
			).is_greater(SHORTEST)


func test_every_building_of_the_wing_stands_on_it() -> void:
	for wing: PortWing in _wings():
		var outline: PackedVector2Array = PortOutline.outline_of(wing)
		for piece: StringName in wing.quay + wing.yard:
			var depth: float = (PortWing.PIECES[wing.building][piece] as Vector2).y
			for along: float in [-0.45, 0.0, 0.45]:
				for out: float in [depth + 0.2, 0.0, 1.4]:
					var point: Vector2 = PortOutline.point_at(
						wing, piece, wing.middles[piece] + along * wing.length_of(piece), out
					)
					assert_bool(Geometry2D.is_point_in_polygon(point, outline)).override_failure_message(
						"%s : %s sans sol en %s" % [_title(wing), piece, point]
					).is_true()


func test_floors_never_cover_each_other() -> void:
	for port: Vector2 in _map.all_ports():
		var floors: Array[PackedVector2Array] = [PortOutline.port_floor()]
		for wing: PortWing in _map.port_plan(port).wings.values():
			floors.append(PortOutline.outline_of(wing))
		for first: int in floors.size():
			for second: int in range(first + 1, floors.size()):
				var shared: float = 0.0
				for part: PackedVector2Array in Geometry2D.intersect_polygons(floors[first], floors[second]):
					shared += PortOutline.area_of(part)
				assert_float(shared).is_less(0.01)


## Une seule couche de dalles, toutes de la même taille et dans l'axe du port.
func test_slabs_keep_their_size_and_direction() -> void:
	for camp: int in CAMPS:
		var size: float = WingFloor.TILE if camp == Faction.PIRATE else WingFloor.PAVERS
		for wing: PortWing in _wings():
			var paved: float = 0.0
			var surface: Array = _mesh_of(wing, camp).surface_get_arrays(0)
			var points: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
			var places: PackedVector2Array = surface[Mesh.ARRAY_TEX_UV]
			var corners: PackedInt32Array = surface[Mesh.ARRAY_INDEX]
			for index: int in range(0, corners.size(), 3):
				var a: int = corners[index]
				if absf(points[a].y - WingFloor.GROUND) > 0.001 or (
					(surface[Mesh.ARRAY_NORMAL] as PackedVector3Array)[a].y < 0.9
				):
					continue
				for corner: int in [1, 2]:
					var b: int = corners[index + corner]
					var gap: Vector3 = (points[b] - points[a]) / size * 0.98
					var place: Vector2 = (places[b] - places[a]) * WingFloor.ATLAS
					assert_float(absf(place.x)).is_equal_approx(absf(gap.x), 0.005)
					assert_float(absf(place.y)).is_equal_approx(absf(gap.z), 0.005)
				paved += (points[corners[index + 1]] - points[a]).cross(
					points[corners[index + 2]] - points[a]
				).length() / 2.0
			assert_float(paved).is_equal_approx(PortOutline.area_of(PortOutline.outline_of(wing)), 0.2)


## Le sol d'une aile finie, comme celui de son chantier, vient d'ici et non du modèle.
func test_the_port_lays_one_floor_per_wing() -> void:
	var port: Vector2 = _map.port_sites[0]
	var node: PortNode = auto_free((load("res://game/ports/port_node.tscn") as PackedScene).instantiate())
	add_child(node)
	node.set_faction(Faction.PIRATE)
	var wing: PortWing = _map.port_plan(port).wings[Building.WAREHOUSE]
	node.add_worksite(1, Building.WAREHOUSE, wing.heart(), 0.0, wing)
	assert_int(node.find_children("Floor", "MeshInstance3D", true, false).size()).is_equal(1)
	assert_array(node.find_children("court_*", "", true, false)).is_empty()


func _mesh_of(wing: PortWing, camp: int) -> Mesh:
	var model: MeshInstance3D = auto_free(WingFloor.create(wing, camp))
	return model.mesh


func _wings() -> Array[PortWing]:
	var wings: Array[PortWing] = []
	for port: Vector2 in _map.all_ports():
		wings.append_array(_map.port_plan(port).wings.values())
	return wings


func _title(wing: PortWing) -> String:
	return "%s, côté %d, port en %s" % [
		Building.NAMES[wing.building], wing.side, wing.line_of(wing.quay[0]).at(wing.side, 0.0),
	]
