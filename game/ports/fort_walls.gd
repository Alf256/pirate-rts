class_name FortWalls
extends RefCounted
## Enceinte d'un port devenu Fort : des murs qui suivent le bord de ses ailes, bâties ou en
## chantier, et ferment ses flancs quand il n'en a pas. Ils partent du bout du quai et
## rejoignent les bastions, côté terres. Tout est en mètres des maquettes, dans l'axe du port,
## comme `WingFloor`.

## Longueur d'un pan et demi-largeur de la porte (`tools/models/rampart.js`).
const LENGTH: float = 2.0
const GATE: float = 1.45
## Du bord du quai au pied intérieur du mur.
const GAP: float = 0.12
## Les creux du contour plus étroits que le double sont fermés par un mur droit.
const HOLLOW: float = 2.2
## Écart permis entre le mur, fait de pans droits, et le contour.
const SMOOTH: float = 0.3
## Demi-côté du donjon où les murs s'arrêtent, bastions compris.
const KEEP: float = 5.3
## Un tournant plus fort porte une tour, et un pan plus long en a une au milieu.
const CORNER: float = 0.5
const FARTHEST: float = 11.0
## Entre deux tours, et entre une tour et une porte.
const TOWER_GAP: float = 2.6
## Une porte s'ouvre dans le mur le plus proche, à cette distance au plus.
const REACH: float = 5.0
## Le mur s'arrête avant le bord de l'eau.
const BEACH: float = 1.2
## Premier stade du chantier où les murs se voient, à mi-hauteur.
const LOW_STAGE: int = 2
const LANTERN: String = "lantern"


## L'enceinte de ce port, prête à poser dans la scène. `wings` : ses ailes, bâties ou en
## chantier. `level` : celui du Fort, 0 pendant ses travaux.
static func create(
	plan: PortPlan, wings: Array[PortWing], faction: int, level: int, height: float
) -> MeshInstance3D:
	var walls := MeshInstance3D.new()
	walls.name = "Walls"
	_build(walls, pieces_of(plan, wings), FactionModels.FORT_WALLS[FactionLook.of(faction)], level)
	walls.transform = WingFloor.axes_of(plan.shore, height)
	return walls


## Les murs, du bout du quai au donjon, un par flanc du port.
static func lines_of(plan: PortPlan, wings: Array[PortWing]) -> Array[PackedVector2Array]:
	var lines: Array[PackedVector2Array] = []
	for side: int in [-1, 1]:
		var wing: PortWing = null
		for built: PortWing in wings:
			if built.side == side:
				wing = built
		var line: PackedVector2Array = _line_along(plan, wing, side)
		if line.size() > 1:
			lines.append(line)
	return lines


## Milieu du donjon.
static func keep_of(plan: PortPlan) -> Vector2:
	return into_port(plan, plan.citadel())


## Ce point de la carte, dans le plan du port.
static func into_port(plan: PortPlan, point: Vector2) -> Vector2:
	return (point - plan.shore.at(1, 0.0)).rotated(-plan.shore.sea().angle()) / PortWing.METRE


static func _line_along(plan: PortPlan, wing: PortWing, side: int) -> PackedVector2Array:
	var keep: Vector2 = keep_of(plan)
	var half: float = WingFloor.PORT_HALF + GAP
	if wing == null:
		return PackedVector2Array([
			Vector2(PortWing.FRONT - BEACH, side * half), Vector2(keep.x + KEEP, side * half),
		])
	var outline: PackedVector2Array = WingFloor.outline_of(wing)
	# Le quai du port et le donjon ferment le contour : le mur ne passe pas entre eux.
	var core: PackedVector2Array = WingFloor.box(Rect2(
		keep.x - KEEP, -half, PortWing.FRONT + 1.0 - keep.x + KEEP, half * 2.0
	))
	var whole: PackedVector2Array = WingFloor.largest(Geometry2D.merge_polygons(outline, core))
	for change: float in [HOLLOW, -HOLLOW, GAP]:
		whole = WingFloor.largest(Geometry2D.offset_polygon(whole, change, Geometry2D.JOIN_MITER))
	# Il commence sur l'autre flanc, là où il n'y a pas de mur à couper en deux.
	var ring: PackedVector2Array = _ring_from(whole, Vector2(keep.x - KEEP, -side * half))
	var sea: PackedVector2Array = _water(wing)
	var longest: PackedVector2Array = []
	for part: PackedVector2Array in Geometry2D.clip_polyline_with_polygon(ring, sea):
		for piece: PackedVector2Array in Geometry2D.clip_polyline_with_polygon(
			part, WingFloor.box(Rect2(keep.x - 20.0, -half - 0.2, 40.0, half * 2.0 + 0.4))
		):
			if _length_of(piece) > _length_of(longest):
				longest = piece
	if longest.is_empty():
		return longest
	if longest[0].x < longest[-1].x:
		longest.reverse()
	# Le mur va jusqu'au flanc du donjon.
	longest.append(Vector2(clampf(longest[-1].x, keep.x - KEEP + 1.0, keep.x + KEEP), side * (half - 1.0)))
	return _straight(longest, SMOOTH)


## L'eau et le tablier de bois devant cette aile : là, le port reste ouvert.
static func _water(wing: PortWing) -> PackedVector2Array:
	return WingFloor.turned(WingFloor.band(
		wing, wing.quay[0], 0.0, wing.end() + 3.0, PortWing.FRONT - BEACH, PortWing.FRONT + 12.0
	)[0])


## Le contour fermé, qui commence au point le plus proche de `corner`.
static func _ring_from(outline: PackedVector2Array, corner: Vector2) -> PackedVector2Array:
	var first: int = 0
	for index: int in outline.size():
		if outline[index].distance_to(corner) < outline[first].distance_to(corner):
			first = index
	return outline.slice(first) + outline.slice(0, first + 1)


static func _length_of(line: PackedVector2Array) -> float:
	var length: float = 0.0
	for index: int in range(1, line.size()):
		length += line[index].distance_to(line[index - 1])
	return length


## La même ligne avec le moins de points possible, à `gap` près.
static func _straight(line: PackedVector2Array, gap: float) -> PackedVector2Array:
	var farthest: int = 0
	var worst: float = gap
	for index: int in range(1, line.size() - 1):
		var away: float = line[index].distance_to(
			Geometry2D.get_closest_point_to_segment(line[index], line[0], line[-1])
		)
		if away > worst:
			worst = away
			farthest = index
	if farthest == 0:
		return PackedVector2Array([line[0], line[-1]])
	var start: PackedVector2Array = _straight(line.slice(0, farthest + 1), gap)
	start.append_array(_straight(line.slice(farthest), gap).slice(1))
	return start


## Où s'ouvre une porte : son pan de mur et la distance depuis le début de celui-ci.
static func _gates_of(
	plan: PortPlan, wings: Array[PortWing], line: PackedVector2Array
) -> Dictionary[int, PackedFloat32Array]:
	var gates: Dictionary[int, PackedFloat32Array] = {}
	for wing: PortWing in wings:
		for door: Doorway in wing.doors():
			var place: Vector2 = into_port(plan, door.place)
			var best: int = -1
			var nearest: float = REACH
			for index: int in line.size() - 1:
				var length: float = line[index].distance_to(line[index + 1])
				var away: float = place.distance_to(
					Geometry2D.get_closest_point_to_segment(place, line[index], line[index + 1])
				)
				if length > GATE * 2.0 and away < nearest:
					nearest = away
					best = index
			if best < 0:
				continue
			var from: Vector2 = line[best]
			var span: float = from.distance_to(line[best + 1])
			var along: float = (place - from).dot((line[best + 1] - from) / span)
			if not gates.has(best):
				gates[best] = PackedFloat32Array()
			gates[best].append(clampf(along, GATE, span - GATE))
	return gates


## Chaque morceau : son nom, puis sa place.
static func pieces_of(
	plan: PortPlan, wings: Array[PortWing]
) -> Array[Array]:
	var pieces: Array[Array] = []
	for line: PackedVector2Array in lines_of(plan, wings):
		# L'extérieur est à gauche ou à droite selon le flanc.
		var outward: float = -signf(line[0].y) * signf(line[0].x - line[-1].x)
		var gates: Dictionary[int, PackedFloat32Array] = _gates_of(plan, wings, line)
		var towers: PackedVector2Array = []
		var openings: PackedVector2Array = []
		for index: int in line.size() - 1:
			var way: Vector2 = (line[index + 1] - line[index]).normalized()
			var normal: Vector2 = way.rotated(outward * PI / 2.0)
			var length: float = line[index].distance_to(line[index + 1])
			var from: float = 0.0
			var stops: PackedFloat32Array = gates.get(index, PackedFloat32Array())
			stops.sort()
			for stop: float in stops:
				_add_walls(pieces, line[index] + way * from, way, normal, stop - GATE - from)
				pieces.append([&"gate", _placed(line[index] + way * stop, normal, 1.0)])
				openings.append(line[index] + way * stop)
				from = stop + GATE
			_add_walls(pieces, line[index] + way * from, way, normal, length - from)
		for index: int in line.size():
			var turn: float = PI
			if index > 0 and index < line.size() - 1:
				turn = absf((line[index] - line[index - 1]).angle_to(line[index + 1] - line[index]))
			if turn < CORNER or index == line.size() - 1:
				continue
			var way: Vector2 = line[mini(index + 1, line.size() - 1)] - line[maxi(index - 1, 0)]
			_add_tower(pieces, towers, openings, line[index], way.normalized().rotated(outward * PI / 2.0))
		for index: int in line.size() - 1:
			var length: float = line[index].distance_to(line[index + 1])
			if length > FARTHEST:
				var way: Vector2 = (line[index + 1] - line[index]) / length
				_add_tower(
					pieces, towers, openings, line[index] + way * length / 2.0,
					way.rotated(outward * PI / 2.0)
				)
	return pieces


static func _add_tower(
	pieces: Array[Array], towers: PackedVector2Array, openings: PackedVector2Array, place: Vector2,
	normal: Vector2
) -> void:
	for other: Vector2 in towers + openings:
		if other.distance_to(place) < TOWER_GAP:
			return
	towers.append(place)
	pieces.append([&"tower", _placed(place, normal, 1.0)])


## Des pans étirés de la même façon, bout à bout.
static func _add_walls(
	pieces: Array[Array], from: Vector2, way: Vector2, normal: Vector2, length: float
) -> void:
	if length < 0.05:
		return
	var count: int = maxi(roundi(length / LENGTH), 1)
	for index: int in count:
		pieces.append([&"wall", _placed(
			from + way * (index + 0.5) * length / count, normal, length / count / LENGTH
		)])


static func _placed(place: Vector2, normal: Vector2, stretch: float) -> Transform3D:
	var outward := Vector3(normal.x, 0.0, normal.y)
	return Transform3D(
		Basis(outward, Vector3.UP, outward.cross(Vector3.UP) * stretch),
		Vector3(place.x, 0.0, place.y)
	)


## Un seul maillage par matière pour toute l'enceinte, et ses lanternes.
static func _build(walls: MeshInstance3D, pieces: Array[Array], scene: PackedScene, level: int) -> void:
	var models: Node = scene.instantiate()
	var tools: Dictionary[String, SurfaceTool] = {}
	for model: Node in models.find_children("*_*", "Node3D", true, false):
		var words: PackedStringArray = model.name.split("_")
		var since: int = words[1].to_int()
		if words[0] == LANTERN or since > level or (level > 0 and since == 0):
			continue
		for piece: Array in pieces:
			if words[0] != piece[0]:
				continue
			for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
				var material: String = part.mesh.surface_get_material(0).resource_name
				if not tools.has(material):
					tools[material] = SurfaceTool.new()
				tools[material].append_from(part.mesh, 0, piece[1] as Transform3D)
			for mark: Node3D in model.find_children(LANTERN + "_*", "Node3D", true, false):
				var lantern := Node3D.new()
				walls.add_child(lantern)
				lantern.name = "%s_%d" % [LANTERN, walls.get_child_count()]
				lantern.transform = (piece[1] as Transform3D) * mark.transform
	models.free()
	var mesh := ArrayMesh.new()
	for material: String in tools:
		tools[material].commit(mesh)
	walls.mesh = mesh
	for index: int in tools.size():
		walls.set_surface_override_material(index, FactionModels.MATERIALS[tools.keys()[index]])
