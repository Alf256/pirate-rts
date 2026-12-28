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
## Côté d'une image de pierre ou de planches (`tools/models/builder.js`), puis son bord inutilisé.
const TILE: float = 3.2
## Côté d'une image de pavés : la même que `PAVERS` sur le quai du port.
const PAVERS: float = 1.3
const TILE_MARGIN: float = 0.01
const ATLAS := Vector2(4.0, 5.0)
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


static func _mesh_of(wing: PortWing, look: Array) -> ArrayMesh:
	var outline: PackedVector2Array = PortOutline.outline_of(wing)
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
	return PortOutline.box(Rect2(Vector2(cell.position) * size, Vector2(cell.size) * size))


## La bordure, par morceaux d'une case : [contour, case]. Le tablier et le bord qui touche le
## port n'en ont pas.
static func _curbs_of(wing: PortWing, outline: PackedVector2Array) -> Array[Array]:
	var inner: PackedVector2Array = PortOutline.largest(
		Geometry2D.offset_polygon(outline, -CURB_WIDTH, Geometry2D.JOIN_MITER)
	)
	var width: float = CURB_WIDTH * PortWing.METRE
	var bare: Array[PackedVector2Array] = PortOutline.band(
		wing, wing.quay[0], PortWing.PORT_EDGE - 2.0, wing.end() - width,
		PortWing.FRONT - DECK, PortWing.FRONT + 1.0
	)
	bare.append(Geometry2D.offset_polygon(PortOutline.port_floor(), CURB_WIDTH + 0.02, Geometry2D.JOIN_MITER)[0])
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
