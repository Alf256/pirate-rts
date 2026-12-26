class_name PortWalls
extends Node3D
## Agrandit un port jusqu'à une de ses extensions, selon `PortEnclosure` : cour pavée,
## remparts et quai, à la façon de son camp. Ils avancent avec les travaux et s'ouvrent là où
## passe une route.

const MODELS: Dictionary[int, Dictionary] = {
	Faction.ENGLISH: {
		&"wall": preload("res://assets/models/rampart_wall_english.glb"),
		&"post": preload("res://assets/models/rampart_post_english.glb"),
		&"tower": preload("res://assets/models/rampart_tower_english.glb"),
		&"quay": preload("res://assets/models/rampart_quay_english.glb"),
		&"flag": preload("res://assets/models/rampart_flag_english.glb"),
	},
	Faction.FRENCH: {
		&"wall": preload("res://assets/models/rampart_wall_french.glb"),
		&"post": preload("res://assets/models/rampart_post_french.glb"),
		&"tower": preload("res://assets/models/rampart_tower_french.glb"),
		&"quay": preload("res://assets/models/rampart_quay_french.glb"),
		&"flag": preload("res://assets/models/rampart_flag_french.glb"),
	},
	Faction.SPANISH: {
		&"wall": preload("res://assets/models/rampart_wall_spanish.glb"),
		&"post": preload("res://assets/models/rampart_post_spanish.glb"),
		&"tower": preload("res://assets/models/rampart_tower_spanish.glb"),
		&"quay": preload("res://assets/models/rampart_quay_spanish.glb"),
		&"flag": preload("res://assets/models/rampart_flag_spanish.glb"),
	},
	Faction.PIRATE: {
		&"wall": preload("res://assets/models/rampart_wall_pirate.glb"),
		&"post": preload("res://assets/models/rampart_post_pirate.glb"),
		&"tower": preload("res://assets/models/rampart_tower_pirate.glb"),
		&"quay": preload("res://assets/models/rampart_quay_pirate.glb"),
		&"flag": preload("res://assets/models/rampart_flag_pirate.glb"),
	},
}
const GUN: PackedScene = preload("res://assets/models/rampart_gun.glb")
## Ce qui attend contre les murs d'un entrepôt, puis d'un chantier naval.
const CARGO: PackedScene = preload("res://assets/models/yard_cargo.glb")
const TIMBER: PackedScene = preload("res://assets/models/yard_timber.glb")
## Longueur d'un morceau de mur ou de quai, déjà à l'échelle de la ville.
const PIECE: float = 1.243
## Un tas de marchandises tient dans ce rayon, à cette distance du mur.
const PILE_RADIUS: float = 1.3
const PILE_GAP: float = 0.85
## Une route passe entre deux piliers, avec cet écart.
const GATE_MARGIN: float = 0.25
## Niveaux où les coins deviennent des tours, où un drapeau y monte, où le quai a ses canons.
const TOWER_LEVEL: int = 3
const FLAG_LEVEL: int = 4
const GUN_LEVEL: int = 5
## Écart entre deux points du sol de la cour.
const CELL: float = 0.45
## La cour s'arrête sous les murs.
const INSET: float = 0.15

var _enclosure: PortEnclosure
var _ground: Callable
var _faction: int
var _level: int = 1
var _progress: float = -1.0
var _roads: Array[PackedVector2Array] = []
## Morceaux posés, du port vers le bout : ils apparaissent dans cet ordre.
var _pieces: Array[Node3D] = []


## `ground` donne la hauteur du sol en un point de la carte.
func setup(enclosure: PortEnclosure, faction: int, ground: Callable) -> void:
	_enclosure = enclosure
	_faction = faction
	_ground = ground


## `progress` : part des travaux déjà faite, de 0 à 1.
func show_state(roads: Array[PackedVector2Array], level: int, progress: float) -> void:
	if roads != _roads or level != _level or _progress < 0.0:
		_roads = roads
		_level = level
		_build()
	_progress = progress
	for index: int in _pieces.size():
		_pieces[index].visible = index < ceili(progress * _pieces.size())


## Le terrain a changé dessous : tout sera reposé à la prochaine vue.
func forget_ground() -> void:
	_progress = -1.0


func piece_count() -> int:
	return _pieces.size()


func _build() -> void:
	for child: Node in get_children():
		child.queue_free()
	_pieces.clear()
	for court: PortEnclosure.Court in _enclosure.courts:
		_pave(court)
	if not _enclosure.quay.is_empty():
		_line_quay(_enclosure.quay[0], _enclosure.quay[1])
	for rampart: PackedVector2Array in _enclosure.ramparts:
		for index: int in range(1, rampart.size()):
			_raise_wall(rampart[index - 1], rampart[index])
			_store(rampart[index - 1], rampart[index])
			if index < rampart.size() - 1 or _enclosure.quay.size() > 0:
				_mark_corner(rampart[index], index % 2 == 1)


func _raise_wall(from: Vector2, to: Vector2) -> void:
	var count: int = maxi(roundi(from.distance_to(to) / PIECE), 1)
	var was_open: bool = false
	for index: int in count:
		var start: Vector2 = from.lerp(to, float(index) / count)
		var end: Vector2 = from.lerp(to, float(index + 1) / count)
		var is_open: bool = _is_crossed(start, end)
		if is_open != was_open:
			_stand(&"post", start, to - from)
		if not is_open:
			_lay(&"wall", start, end)
		was_open = is_open
	if was_open:
		_stand(&"post", to, to - from)


## Des marchandises au milieu de chaque grand mur, du côté de la cour, une de plus aux
## niveaux 2 et 4.
func _store(from: Vector2, to: Vector2) -> void:
	var length: float = from.distance_to(to)
	if length < PILE_RADIUS * 4.0:
		return
	var inward: Vector2 = (to - from).orthogonal().normalized()
	var middle: Vector2 = (from + to) / 2.0
	if not _enclosure.has_court_at(middle + inward * PILE_GAP):
		inward = -inward
	for index: int in 1 + _level / 2:
		var shift: float = PILE_RADIUS * 2.1 * ceilf(index / 2.0) * (1.0 if index % 2 == 0 else -1.0)
		var place: Vector2 = middle + (to - from).normalized() * shift + inward * PILE_GAP
		if absf(shift) + PILE_RADIUS < length / 2.0 and not _is_crossed(place, place, PILE_RADIUS):
			# Le mur est du côté de -Z.
			_place(TIMBER if _enclosure.quay.size() > 0 else CARGO, place, -inward.orthogonal())


## Vrai si une route passe à moins de `margin` de cette ligne.
func _is_crossed(from: Vector2, to: Vector2, margin: float = GATE_MARGIN) -> bool:
	for road: PackedVector2Array in _roads:
		for index: int in range(1, road.size()):
			var nearest: PackedVector2Array = Geometry2D.get_closest_points_between_segments(
				from, to, road[index - 1], road[index]
			)
			if nearest[0].distance_to(nearest[1]) < RoadNetwork.HALF_WIDTH + margin:
				return true
	return false


## L'eau est à l'opposé de la cour.
func _line_quay(from: Vector2, to: Vector2) -> void:
	var middle: Vector2 = Vector2.ZERO
	for corner: Vector2 in _enclosure.courts[0].outline:
		middle += corner / _enclosure.courts[0].outline.size()
	var is_reversed: bool = (to - from).orthogonal().dot(middle - from) > 0.0
	var count: int = maxi(roundi(from.distance_to(to) / PIECE), 1)
	for index: int in count:
		var start: Vector2 = from.lerp(to, float(index) / count)
		var end: Vector2 = from.lerp(to, float(index + 1) / count)
		if is_reversed:
			_lay(&"quay", end, start)
		else:
			_lay(&"quay", start, end)
		if _level >= GUN_LEVEL and index % 2 == 1:
			var inward: Vector2 = (middle - from).project((to - from).orthogonal()).normalized()
			_place(GUN, (start + end) / 2.0 + inward * 0.9, -inward)


## Une tour sur deux porte un pavillon : là où elles se serrent, il y en aurait trop.
func _mark_corner(corner: Vector2, has_flag: bool) -> void:
	if _level < TOWER_LEVEL:
		_stand(&"post", corner, Vector2.RIGHT)
		return
	_stand(&"tower", corner, Vector2.RIGHT)
	if has_flag and _level >= FLAG_LEVEL:
		_stand(&"flag", corner, Vector2.RIGHT)


## Un morceau tendu entre ces deux points, dont la hauteur suit le sol.
func _lay(piece: StringName, from: Vector2, to: Vector2) -> void:
	var node: Node3D = FactionModels.create(MODELS[_faction][piece])
	add_child(node)
	var start: Vector3 = _on_court(from)
	var end: Vector3 = _on_court(to)
	var along: Vector3 = end - start
	var side: Vector3 = Vector3.UP.cross(along).normalized()
	node.transform = Transform3D(
		Basis(side * ModelScale.BUILDING, Vector3.UP * ModelScale.BUILDING, along / (PIECE / ModelScale.BUILDING)),
		(start + end) / 2.0
	)
	_pieces.append(node)


func _stand(piece: StringName, point: Vector2, ahead: Vector2) -> void:
	_place(MODELS[_faction][piece], point, ahead)


func _place(scene: PackedScene, point: Vector2, ahead: Vector2) -> void:
	var node: Node3D = FactionModels.create(scene)
	add_child(node)
	node.transform = Transform3D(
		Basis(Vector3.UP, MapSpace.to_yaw(ahead.angle())).scaled(Vector3.ONE * ModelScale.BUILDING),
		_on_court(point)
	)
	LanternGlow.light(node, ModelScale.BUILDING)
	_pieces.append(node)


func _on_court(point: Vector2) -> Vector3:
	return MapSpace.to_scene(point) + Vector3.UP * _enclosure.height_at(point, _ground_at(point))


func _ground_at(point: Vector2) -> float:
	return maxf(_ground.call(point) as float, 0.0)


func _pave(court: PortEnclosure.Court) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var area := Rect2(court.outline[0], Vector2.ZERO)
	for corner: Vector2 in court.outline:
		area = area.expand(corner)
	var first := Vector2i((area.position / CELL).floor())
	var last := Vector2i((area.end / CELL).ceil())
	var width: int = last.x - first.x + 1
	var edges: PackedFloat32Array = []
	for y: int in range(first.y, last.y + 1):
		for x: int in range(first.x, last.x + 1):
			var point: Vector2 = Vector2(x, y) * CELL
			var edge: float = court.edge_at(point) + INSET
			edges.append(edge)
			tool.set_uv(Vector2(edge, 0.0))
			tool.add_vertex(
				MapSpace.to_scene(point) + Vector3.UP * court.height_at(point, _ground_at(point))
			)
	for y: int in last.y - first.y:
		for x: int in width - 1:
			var corner: int = y * width + x
			var square: Array[int] = [corner, corner + 1, corner + width, corner + width + 1]
			if square.any(func(index: int) -> bool: return edges[index] < RoadNetwork.SHOULDER):
				for index: int in [0, 1, 2, 1, 3, 2]:
					tool.add_index(square[index])
	tool.generate_normals()
	var surface := MeshInstance3D.new()
	surface.mesh = tool.commit()
	surface.material_override = RoadMesh.material_of(_faction)
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)
