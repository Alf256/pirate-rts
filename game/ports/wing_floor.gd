class_name WingFloor
extends RefCounted
## Sol d'une aile du port : le quai, la rue et les cours du deuxième rang, d'un seul tenant.
## Le contour suit la côte ; les dalles gardent partout la taille et le sens de celles du port.
## Tout est en mètres des maquettes, dans l'axe du port : x vers la mer, y à droite.

## Hauteur du sol, dessus des bordures et pied des murs (`tools/models/ports.js`).
const GROUND: float = 1.65
const CURB: float = 0.12
const FOOT: float = -2.95
const CURB_WIDTH: float = 0.34
## Le tablier de bois, au bord de l'eau, garde ses planches au lieu d'une bordure.
const DECK: float = 1.5
## Le quai du port s'arrête là de chaque côté, et au moins là vers les terres.
const PORT_HALF: float = PortWing.PORT_EDGE / PortWing.METRE
const PORT_BACK: float = -7.0
## La cour passe sous le bord du quai : la rue n'a ni trou ni marche.
const OVERLAP: float = 2.0
## Autour des bâtiments du deuxième rang.
const MARGIN: float = 0.3
## Le contour perd les pointes et les fentes plus étroites que le double.
const CLEANING: float = 0.5
## Bord le plus court du contour.
const SHORTEST: float = 0.3
## Le rivage est relevé à ce pas.
const STEP: float = 0.6
## Côté d'une image de pierre ou de planches (`tools/models/builder.js`), puis son bord inutilisé.
const TILE: float = 3.2
## Côté d'une image de pavés : la même que `PAVERS` sur le quai du port.
const PAVERS: float = 0.8
const TILE_MARGIN: float = 0.01
const ATLAS := Vector2(4.0, 5.0)
const FAR: float = 60.0

const STONE := Vector2(3.0, 0.0)
const PALE_STONE := Vector2(3.0, 2.0)
const PAVING := Vector2(1.0, 3.0)
const DARK_PLANKS := Vector2(1.0, 0.0)
const GREY_PLANKS := Vector2(2.0, 0.0)
## Le sol, sa bordure et son mur, par camp.
const LOOKS: Dictionary[int, Array] = {
	Faction.FRENCH: [PAVING, PALE_STONE, STONE],
	Faction.SPANISH: [PAVING, PALE_STONE, PALE_STONE],
	Faction.PIRATE: [GREY_PLANKS, DARK_PLANKS, DARK_PLANKS],
}


## Pose le sol sous ce modèle d'aile, fini ou en chantier, déjà dans la scène.
static func lay(model: Node3D, wing: PortWing, faction: int) -> void:
	var ground: MeshInstance3D = create(wing, faction)
	model.add_child(ground)
	ground.global_transform = place_of(wing, model.global_position.y)


## Le sol, à poser avec `lay`.
static func create(wing: PortWing, faction: int) -> MeshInstance3D:
	var floor_model := MeshInstance3D.new()
	floor_model.name = "Floor"
	floor_model.mesh = _mesh_of(wing, LOOKS[FactionLook.of(faction)])
	floor_model.material_override = FactionModels.MATERIALS["atlas"]
	return floor_model


## `height` : celle du quai du port.
static func place_of(wing: PortWing, height: float) -> Transform3D:
	return axes_of(wing.line_of(wing.quay[0]), height)


## Du plan du port, en mètres des maquettes, à la scène.
static func axes_of(shore: Waterfront, height: float) -> Transform3D:
	return Transform3D(
		Basis(
			MapSpace.to_scene(shore.sea()), Vector3.UP, MapSpace.to_scene(shore.sea().orthogonal() * -1.0)
		).scaled_local(Vector3.ONE * PortWing.METRE),
		MapSpace.to_scene(shore.at(1, 0.0)) + Vector3.UP * height
	)


## Le bord du sol, sans pointe ni marche.
static func outline_of(wing: PortWing) -> PackedVector2Array:
	var bands: Array[PackedVector2Array] = band(
		wing, wing.quay[0], PortWing.PORT_EDGE - 2.0, wing.end(), PortWing.QUAY_BACK, PortWing.FRONT
	)
	var limits: Array[PackedVector2Array] = _limits_of_court(wing)
	for band: PackedVector2Array in _court_of(wing):
		for limit: PackedVector2Array in limits:
			band = largest(Geometry2D.clip_polygons(band, limit))
		bands.append(band)
	var outline: PackedVector2Array = []
	for band: PackedVector2Array in bands:
		outline = largest(Geometry2D.merge_polygons(outline, band)) if outline else band
	for change: float in [CLEANING, -CLEANING, -CLEANING, CLEANING]:
		outline = largest(Geometry2D.offset_polygon(outline, change, Geometry2D.JOIN_MITER))
	return _simple(largest(Geometry2D.clip_polygons(outline, port_floor())))


## Le quai du port lui-même : l'aile s'y appuie sans le couvrir.
static func port_floor() -> PackedVector2Array:
	return box(Rect2(PORT_BACK, -PORT_HALF, PortWing.FRONT + 1.5 - PORT_BACK, PORT_HALF * 2.0))


## Point du sol à cette distance le long du rang de `piece`.
static func point_at(
	wing: PortWing, piece: StringName, distance: float, out: float
) -> Vector2:
	var shore: Waterfront = wing.line_of(wing.quay[0])
	return (
		wing.line_of(piece).at(wing.side, distance, out * PortWing.METRE) - shore.at(wing.side, 0.0)
	).rotated(-shore.sea().angle()) / PortWing.METRE


## Bande de sol entre deux distances du port et deux profondeurs, en petits morceaux qui se
## recouvrent.
static func band(
	wing: PortWing, piece: StringName, from: float, to: float, back: float, front: float
) -> Array[PackedVector2Array]:
	var count: int = ceili((to - from) / STEP)
	var merged: PackedVector2Array = []
	for index: int in count:
		var start: float = lerpf(from, to, maxf(index - 0.2, 0.0) / count)
		var stop: float = lerpf(from, to, (index + 1.0) / count)
		var part: PackedVector2Array = Geometry2D.convex_hull([
			point_at(wing, piece, start, back), point_at(wing, piece, start, front),
			point_at(wing, piece, stop, front), point_at(wing, piece, stop, back),
		])
		part.remove_at(part.size() - 1)
		merged = largest(Geometry2D.merge_polygons(merged, part)) if merged else part
	return [merged]


## La rue et le fond de chaque cour. Au-delà des bâtiments, la cour continue jusqu'au port et
## jusqu'au bout du quai : `_limits_of_court` la coupe là.
static func _court_of(wing: PortWing) -> Array[PackedVector2Array]:
	var front: float = PortWing.FRONT + OVERLAP
	var bands: Array[PackedVector2Array] = []
	var pieces: Dictionary = PortWing.PIECES[wing.building]
	var backs: Array[float] = []
	for piece: StringName in wing.yard:
		backs.append((pieces[piece] as Vector2).y)
	# La ruelle appartient à la cour la plus profonde.
	var middle: float = _edge_of(wing, 0, 1)
	var other: float = _edge_of(wing, 1, -1)
	var alley: float = other if backs[0] < backs[1] else middle
	var reach: float = 6.0
	bands.append_array(band(
		wing, wing.yard[0], _edge_of(wing, 0, -1) - reach, alley, backs[0], front
	))
	bands.append_array(band(
		wing, wing.yard[1], alley - 0.2, _edge_of(wing, 1, 1) + reach, backs[1], front
	))
	return bands


## Bord d'un tronçon du deuxième rang : -1 vers le port, 1 vers le bout.
static func _edge_of(wing: PortWing, index: int, which: int) -> float:
	var piece: StringName = wing.yard[index]
	return wing.middles[piece] + which * wing.length_of(piece) / 2.0


## La cour s'arrête dans le prolongement du flanc du port et du bout du quai, ou juste après son
## dernier bâtiment s'il les dépasse.
static func _limits_of_court(wing: PortWing) -> Array[PackedVector2Array]:
	var piece: StringName = wing.quay[0]
	var corner: Vector2 = point_at(wing, piece, wing.end(), PortWing.QUAY_BACK)
	var inland: Vector2 = point_at(wing, piece, wing.end(), PortWing.QUAY_BACK - 1.0) - corner
	return [
		_beyond(wing, Vector2(PORT_BACK, wing.side * PORT_HALF), Vector2.LEFT, 0, -1),
		_beyond(wing, corner, inland.normalized(), 1, 1),
	]


## Tout ce qui est de l'autre côté de cette ligne, vers le port (-1) ou vers le large (1).
static func _beyond(
	wing: PortWing, corner: Vector2, inland: Vector2, index: int, which: int
) -> PackedVector2Array:
	var away: Vector2 = Vector2(0.0, wing.side * which)
	away = (away - inland * away.dot(inland)).normalized()
	var piece: StringName = wing.yard[index]
	var edge: float = _edge_of(wing, index, which)
	var depth: float = (PortWing.PIECES[wing.building][piece] as Vector2).y
	var past: float = 0.0
	for out: float in [PortWing.FRONT, depth]:
		past = maxf(past, (point_at(wing, piece, edge, out) - corner).dot(away) + MARGIN)
	var from: Vector2 = corner + away * past
	var limit: PackedVector2Array = [
		from - inland * FAR, from + inland * FAR,
		from + (inland + away) * FAR, from + (away - inland) * FAR,
	]
	return turned(limit)


static func box(rect: Rect2) -> PackedVector2Array:
	return turned([
		rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
		Vector2(rect.position.x, rect.end.y),
	])


static func turned(polygon: PackedVector2Array) -> PackedVector2Array:
	if Geometry2D.is_polygon_clockwise(polygon):
		polygon.reverse()
	return polygon


static func area_of(polygon: PackedVector2Array) -> float:
	var area: float = 0.0
	for index: int in polygon.size():
		area += polygon[index - 1].cross(polygon[index]) / 2.0
	return absf(area)


static func largest(polygons: Array[PackedVector2Array]) -> PackedVector2Array:
	var largest: PackedVector2Array = []
	for polygon: PackedVector2Array in polygons:
		if area_of(polygon) > area_of(largest):
			largest = polygon
	return largest


## Sans les points qui ne changent pas la ligne, ni les bords plus courts que `SHORTEST`.
static func _simple(polygon: PackedVector2Array) -> PackedVector2Array:
	var index: int = 0
	while index < polygon.size() and polygon.size() > 4:
		var next: int = (index + 1) % polygon.size()
		var useless: int = -1
		if _bump(polygon, index) < 0.02:
			useless = index
		elif polygon[index].distance_to(polygon[next]) < SHORTEST:
			useless = index if _bump(polygon, index) < _bump(polygon, next) else next
		if useless < 0:
			index += 1
			continue
		polygon.remove_at(useless)
		index = maxi(index - 2, 0)
	return polygon


## De combien ce point s'écarte de la ligne entre ses deux voisins.
static func _bump(polygon: PackedVector2Array, index: int) -> float:
	return polygon[index].distance_to(Geometry2D.get_closest_point_to_segment(
		polygon[index], polygon[index - 1], polygon[(index + 1) % polygon.size()]
	))


static func _mesh_of(wing: PortWing, look: Array) -> ArrayMesh:
	var outline: PackedVector2Array = outline_of(wing)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var size: float = PAVERS if look[0] == PAVING else TILE
	for cell: Rect2i in _cells(outline, size):
		for part: PackedVector2Array in Geometry2D.intersect_polygons(outline, _tile_box(cell, size)):
			_lay(tool, part, cell.position, look[0], GROUND, size)
	for curb: Array in _curbs_of(wing, outline):
		_lay(tool, curb[0], curb[1], look[1], GROUND + CURB)
		_raise(tool, curb[0], look[1], GROUND, GROUND + CURB)
	_raise(tool, outline, look[2], FOOT, GROUND)
	tool.index()
	tool.generate_tangents()
	return tool.commit()


## Cases de ce côté que touche ce polygone.
static func _cells(polygon: PackedVector2Array, size: float = TILE) -> Array[Rect2i]:
	var box := Rect2(polygon[0], Vector2.ZERO)
	for point: Vector2 in polygon:
		box = box.expand(point)
	var cells: Array[Rect2i] = []
	for x: int in range(floori(box.position.x / size), ceili(box.end.x / size)):
		for y: int in range(floori(box.position.y / size), ceili(box.end.y / size)):
			cells.append(Rect2i(x, y, 1, 1))
	return cells


static func _tile_box(cell: Rect2i, size: float = TILE) -> PackedVector2Array:
	return box(Rect2(Vector2(cell.position) * size, Vector2(cell.size) * size))


## La bordure, par morceaux d'une case : [contour, case]. Le tablier et le bord qui touche le
## port n'en ont pas.
static func _curbs_of(wing: PortWing, outline: PackedVector2Array) -> Array[Array]:
	var inner: PackedVector2Array = largest(
		Geometry2D.offset_polygon(outline, -CURB_WIDTH, Geometry2D.JOIN_MITER)
	)
	var width: float = CURB_WIDTH * PortWing.METRE
	var bare: Array[PackedVector2Array] = band(
		wing, wing.quay[0], PortWing.PORT_EDGE - 2.0, wing.end() - width,
		PortWing.FRONT - DECK, PortWing.FRONT + 1.0
	)
	bare.append(Geometry2D.offset_polygon(port_floor(), CURB_WIDTH + 0.02, Geometry2D.JOIN_MITER)[0])
	var curbs: Array[Array] = []
	for cell: Rect2i in _cells(outline):
		var parts: Array[PackedVector2Array] = Geometry2D.intersect_polygons(outline, _tile_box(cell))
		for hole: PackedVector2Array in [inner] + bare:
			var left: Array[PackedVector2Array] = []
			for part: PackedVector2Array in parts:
				left.append_array(Geometry2D.clip_polygons(part, hole))
			parts = left
		for part: PackedVector2Array in parts:
			curbs.append([part, cell.position])
	return curbs


## Dessus d'un morceau qui tient dans une case.
static func _lay(
	tool: SurfaceTool, polygon: PackedVector2Array, cell: Vector2i, image: Vector2, height: float,
	size: float = TILE
) -> void:
	var corners: PackedInt32Array = Geometry2D.triangulate_polygon(polygon)
	for index: int in range(0, corners.size(), 3):
		var points: PackedVector3Array = []
		var places: PackedVector2Array = []
		for corner: int in 3:
			var point: Vector2 = polygon[corners[index + corner]]
			points.append(Vector3(point.x, height, point.y))
			places.append(_place_in(image, point / size, cell))
		_add(tool, points, places, Vector3.UP)


## Les flancs de ce contour, entre deux hauteurs.
static func _raise(
	tool: SurfaceTool, polygon: PackedVector2Array, image: Vector2, low: float, high: float
) -> void:
	var outward: float = 1.0 if Geometry2D.is_polygon_clockwise(polygon) else -1.0
	var run: float = 0.0
	for index: int in polygon.size():
		var from: Vector2 = polygon[index - 1]
		var to: Vector2 = polygon[index]
		var length: float = from.distance_to(to)
		if length < 0.001:
			continue
		var side: Vector2 = (to - from).rotated(outward * PI / 2.0) / length
		var normal := Vector3(side.x, 0.0, side.y)
		var along: float = run
		while along < run + length - 0.001:
			var column: int = floori(along / TILE + 0.0001)
			var next: float = minf((column + 1) * TILE, run + length)
			var top: float = high
			while top > low + 0.001:
				var row: int = floori((high - top) / TILE + 0.0001)
				var bottom: float = maxf(high - (row + 1) * TILE, low)
				var points: PackedVector3Array = []
				var places: PackedVector2Array = []
				for corner: Vector2 in [
					Vector2(along, top), Vector2(next, top), Vector2(next, bottom), Vector2(along, bottom),
				]:
					var point: Vector2 = from.lerp(to, (corner.x - run) / length)
					points.append(Vector3(point.x, corner.y, point.y))
					places.append(_place_in(
						image, Vector2(corner.x, high - corner.y) / TILE, Vector2i(column, row)
					))
				for order: PackedInt32Array in [
					PackedInt32Array([0, 1, 2]), PackedInt32Array([0, 2, 3]),
				]:
					_add(
						tool, [points[order[0]], points[order[1]], points[order[2]]],
						[places[order[0]], places[order[1]], places[order[2]]], normal
					)
				top = bottom
			along = next
		run += length


## Une case sur deux est en miroir : les images se touchent sans couture.
static func _place_in(image: Vector2, point: Vector2, cell: Vector2i) -> Vector2:
	var share: Vector2 = (point - Vector2(cell)).clamp(Vector2.ZERO, Vector2.ONE)
	if posmod(cell.x, 2) == 1:
		share.x = 1.0 - share.x
	if posmod(cell.y, 2) == 1:
		share.y = 1.0 - share.y
	return (image + Vector2.ONE * TILE_MARGIN + share * (1.0 - 2.0 * TILE_MARGIN)) / ATLAS


## Un triangle, tourné vers `normal`.
static func _add(
	tool: SurfaceTool, points: PackedVector3Array, places: PackedVector2Array, normal: Vector3
) -> void:
	var turn: Vector3 = (points[1] - points[0]).cross(points[2] - points[0])
	if turn.length() < 0.00001:
		return
	for corner: int in ([0, 1, 2] if turn.dot(normal) < 0.0 else [0, 2, 1]):
		tool.set_normal(normal)
		tool.set_uv(places[corner])
		# Toute la lumière : rien ne l'assombrit (`solid.gdshader`).
		tool.set_uv2(Vector2.RIGHT)
		tool.add_vertex(points[corner])
