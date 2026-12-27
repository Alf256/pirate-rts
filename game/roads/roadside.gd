class_name Roadside
extends Node3D
## Bords de la chaussée d'un port : bordure de pierre des Français, galets des Espagnols,
## planches en travers des Pirates, puis les bornes, l'herbe et les lanternes.

const PIECES: PackedScene = preload("res://assets/roads/roadside.glb")
const MATERIAL: ShaderMaterial = preload("res://game/roads/roadside.tres")
const GLASS: ShaderMaterial = preload("res://game/roads/roadside_glass.tres")
const KERBS: Dictionary[int, StringName] = {
	Faction.ENGLISH: &"kerb", Faction.FRENCH: &"kerb", Faction.SPANISH: &"pebble",
}
const KERB_STEPS: Dictionary[StringName, float] = {&"kerb": 0.46, &"pebble": 0.24}
const PLANK_STEP: float = 0.33
const BORNES: Dictionary[int, StringName] = {
	Faction.ENGLISH: &"borne_french", Faction.FRENCH: &"borne_french",
	Faction.SPANISH: &"borne_spanish", Faction.PIRATE: &"borne_pirate",
}
const LAMPS: Dictionary[int, StringName] = {
	Faction.ENGLISH: &"lamp_french", Faction.FRENCH: &"lamp_french",
	Faction.SPANISH: &"lamp_spanish", Faction.PIRATE: &"lamp_pirate",
}
## Écart entre deux lanternes, et entre deux bornes.
const LAMP_STEP: float = 8.0
const BORNE_STEP: float = 5.0
## Dessus d'une planche dans son modèle (`tools/models/road_pieces.py`).
const PLANK_TOP: float = 0.087
const TUFT_STEP: float = 0.9
## Un objet posé au bord s'écarte d'autant de la chaussée.
const VERGE: float = 0.22
## De part et d'autre d'une pièce, pour mesurer la pente.
const SLOPE_STEP: float = 0.25
## Une lanterne ou une borne laisse aussi libres les abords d'une entrée.
const DOOR_ROOM: float = 0.8
const HALO_LIFT: float = 0.8

static var _meshes: Dictionary[StringName, Mesh] = {}
## Place de la flamme de chaque lanterne.
static var _flames: Dictionary[StringName, Vector3] = {}

## Place de chaque pièce posée en nombre, par modèle. Sans carte graphique, un `MultiMesh` ne la
## rend pas.
var places_of: Dictionary[StringName, Array] = {}
var _network: RoadNetwork
var _ground: Callable
## Bâtiments et quai : x et y, puis le rayon.
var _walls: PackedVector3Array
var _random := RandomNumberGenerator.new()


## `ground` donne la hauteur du sol en un point de la carte.
func dress(
	network: RoadNetwork, ground: Callable, walls: PackedVector3Array, faction: int
) -> void:
	_load_pieces()
	_network = network
	_ground = ground
	_walls = walls
	# La même route garde les mêmes détails.
	_random.seed = hash(network.squares)
	var look: int = FactionLook.of(faction)
	if look == Faction.PIRATE:
		_lay_planks()
	else:
		_lay_kerbs(KERBS[look])
	_raise_lamps(LAMPS[look])
	_raise_bornes(BORNES[look])
	_sow()


func lamp_count() -> int:
	return find_children("lamp_*", "MeshInstance3D", false, false).size()


func _lay_kerbs(piece: StringName) -> void:
	var step: float = KERB_STEPS[piece]
	var laid: Dictionary[Vector2i, Vector2] = {}
	var places: Array[Transform3D] = []
	for start: Vector2 in _border(step * 0.5):
		var point: Vector2 = _on_edge(start)
		if (
			not is_finite(point.x) or _network.is_before_door(point)
			or _is_near(point, laid, step * 0.94)
		):
			continue
		laid[Vector2i((point / (step * 0.94)).floor())] = point
		var along: Vector2 = _network.away_at(point).orthogonal()
		var turn: float = _random.randf_range(-0.07, 0.07)
		var size: Vector3 = Vector3(1.0, _random.randf_range(0.85, 1.15), 1.0)
		if piece == &"pebble":
			turn = _random.randf_range(-0.6, 0.6)
			size *= _random.randf_range(0.7, 1.25)
		places.append(_lie(point, along.angle() + turn, size))
	_scatter(piece, places)


## Points le long des deux bords de chaque route et autour des places.
func _border(step: float) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for branch: PackedVector2Array in _network.branches:
		var path: PackedVector2Array = RoadNetwork.spread(branch, step)
		for index: int in range(1, path.size()):
			var side: Vector2 = (path[index] - path[index - 1]).normalized().orthogonal()
			for direction: float in [1.0, -1.0]:
				points.append(path[index] + side * direction * RoadNetwork.HALF_WIDTH)
	for square: Vector2 in _network.squares:
		var count: int = ceili(TAU * RoadNetwork.SQUARE / step)
		for index: int in count:
			points.append(square + Vector2.from_angle(TAU * index / count) * RoadNetwork.SQUARE)
	return points


## Ramène ce point au bord de la chaussée, ou renvoie `Vector2.INF` au milieu d'un
## croisement et contre un mur.
func _on_edge(point: Vector2, distance: float = 0.0) -> Vector2:
	if _network.edge_at(point) < -RoadNetwork.HALF_WIDTH * 0.55:
		return Vector2.INF
	for _step: int in 3:
		point -= _network.away_at(point) * (_network.edge_at(point) - distance)
	if absf(_network.edge_at(point) - distance) > 0.07 or _is_walled(point):
		return Vector2.INF
	return point


func _lay_planks() -> void:
	var laid: Dictionary[Vector2i, Vector2] = {}
	var places: Array[Transform3D] = []
	for branch: PackedVector2Array in _network.branches:
		var path: PackedVector2Array = RoadNetwork.spread(branch, PLANK_STEP)
		var patch: float = _random.randf() * TAU
		for index: int in range(1, path.size() - 1):
			var point: Vector2 = path[index]
			# Des passages de planches, puis de la terre battue.
			if sin(index * 0.42 + patch) < -0.35 or _random.randf() < 0.08:
				continue
			if (
				_is_walled(point) or _network.is_before_door(point)
				or _is_near(point, laid, PLANK_STEP * 0.85)
			):
				continue
			laid[Vector2i((point / (PLANK_STEP * 0.85)).floor())] = point
			var heading: float = (path[index + 1] - path[index - 1]).angle()
			var width: float = RoadNetwork.HALF_WIDTH * 2.0 * _random.randf_range(0.86, 1.1)
			var place: Transform3D = _lie(
				point + Vector2.from_angle(heading + PI / 2.0) * _random.randf_range(-0.07, 0.07),
				heading + _random.randf_range(-0.09, 0.09),
				Vector3(1.0, 1.0, width)
			)
			# À plat sur la terre battue, d'où seul son dessus sort.
			place.origin.y += RoadMesh.THICKNESS + RoadMesh.PLANK - PLANK_TOP
			places.append(place)
	_scatter(&"plank", places)


## Une lanterne d'un côté, la suivante de l'autre.
func _raise_lamps(piece: StringName) -> void:
	var stood: PackedVector2Array = []
	for place: Array in _posts(LAMP_STEP, 0.38):
		var point: Vector2 = place[0]
		if _is_close(point, stood, LAMP_STEP * 0.7):
			continue
		stood.append(point)
		var lamp := MeshInstance3D.new()
		lamp.name = "%s_%d" % [piece, stood.size()]
		lamp.mesh = _meshes[piece]
		# Le bras de la lanterne se tend vers la chaussée.
		lamp.transform = _stand(point, (place[1] as Vector2).angle(), Vector3.ONE)
		add_child(lamp)
		NightLamp.post(lamp, lamp.basis * _flames[piece])
		var mark := Node3D.new()
		lamp.add_child(mark)
		mark.position = _flames[piece]
		# Vers la caméra : sinon la lanterne cache son halo.
		LanternGlow.halo(mark, LanternGlow.WIDTH).set_instance_shader_parameter(&"lift", HALO_LIFT)


func _raise_bornes(piece: StringName) -> void:
	var stood: PackedVector2Array = []
	var places: Array[Transform3D] = []
	for lamp: Node3D in find_children("lamp_*", "MeshInstance3D", false, false):
		stood.append(MapSpace.to_map(lamp.position))
	for place: Array in _posts(BORNE_STEP, 0.7):
		var point: Vector2 = place[0]
		if not _is_close(point, stood, BORNE_STEP * 0.6):
			stood.append(point)
			places.append(_stand(point, _random.randf() * TAU, Vector3.ONE * _random.randf_range(0.8, 1.0)))
	_scatter(piece, places)


## Places au bord de la route tous les `step`, un côté puis l'autre, avec la direction de
## la chaussée. `start` : part du premier intervalle avant la première.
func _posts(step: float, start: float) -> Array[Array]:
	var posts: Array[Array] = []
	for branch: PackedVector2Array in _network.branches:
		var path: PackedVector2Array = RoadNetwork.spread(branch, 0.25)
		var next: int = roundi(step * start / 0.25)
		var side: float = 1.0
		while next < path.size() - 1:
			var across: Vector2 = (path[next + 1] - path[next]).normalized().orthogonal() * side
			var point: Vector2 = _on_edge(path[next] + across * RoadNetwork.HALF_WIDTH, VERGE)
			if is_finite(point.x) and not _network.is_before_door(point, DOOR_ROOM):
				posts.append([point, -across])
			next += roundi(step / 0.25)
			side = -side
	return posts


## Touffes d'herbe et petites fleurs au pied des bordures.
func _sow() -> void:
	Vegetation.load_models()
	var places: Dictionary[StringName, Array] = {}
	for start: Vector2 in _border(TUFT_STEP):
		if _random.randf() < 0.45:
			continue
		var point: Vector2 = _on_edge(start, VERGE + _random.randf_range(0.0, 0.2))
		if is_finite(point.x) and not _network.is_before_door(point):
			var model: StringName = [&"grass", &"grass", &"herbs", &"wildflowers", &"pebbles"][
				_random.randi() % 5
			]
			if not places.has(model):
				places[model] = []
			places[model].append(_stand(
				point, _random.randf() * TAU, Vector3.ONE * _random.randf_range(0.35, 0.6)
			))
	for model: StringName in places:
		add_child(Vegetation.stand(model, places[model]))


func _scatter(piece: StringName, places: Array[Transform3D]) -> void:
	places_of[piece] = places
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = _meshes[piece]
	multimesh.instance_count = places.size()
	for index: int in places.size():
		multimesh.set_instance_transform(index, places[index])
	var pieces := MultiMeshInstance3D.new()
	pieces.name = String(piece)
	pieces.multimesh = multimesh
	add_child(pieces)


func _stand(point: Vector2, heading: float, size: Vector3) -> Transform3D:
	var turned := Basis(Vector3.UP, MapSpace.to_yaw(heading)) * Basis.from_scale(size)
	return Transform3D(turned, _on_ground(point))


## De même, couché sur la pente.
func _lie(point: Vector2, heading: float, size: Vector3) -> Transform3D:
	var ahead: Vector2 = Vector2.from_angle(heading) * SLOPE_STEP
	var along: Vector3 = (_on_ground(point + ahead) - _on_ground(point - ahead)).normalized()
	var across: Vector3 = (
		_on_ground(point + ahead.orthogonal()) - _on_ground(point - ahead.orthogonal())
	)
	var up: Vector3 = across.cross(along).normalized()
	if up.y < 0.0:
		up = -up
	return Transform3D(
		Basis(along, up, along.cross(up)) * Basis.from_scale(size), _on_ground(point)
	)


func _on_ground(point: Vector2) -> Vector3:
	return MapSpace.to_scene(point) + Vector3.UP * maxf(_ground.call(point) as float, 0.0)


func _is_walled(point: Vector2) -> bool:
	for wall: Vector3 in _walls:
		if point.distance_to(Vector2(wall.x, wall.y)) < wall.z:
			return true
	return false


static func _is_close(point: Vector2, others: PackedVector2Array, distance: float) -> bool:
	for other: Vector2 in others:
		if other.distance_to(point) < distance:
			return true
	return false


## `laid` range chaque point dans une case de la taille de l'écart voulu.
static func _is_near(point: Vector2, laid: Dictionary[Vector2i, Vector2], step: float) -> bool:
	var cell := Vector2i((point / step).floor())
	for x: int in range(cell.x - 1, cell.x + 2):
		for y: int in range(cell.y - 1, cell.y + 2):
			if laid.has(Vector2i(x, y)) and laid[Vector2i(x, y)].distance_to(point) < step:
				return true
	return false


static func _load_pieces() -> void:
	if not _meshes.is_empty():
		return
	var root: Node = PIECES.instantiate()
	for piece: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for surface: int in piece.mesh.get_surface_count():
			# La seconde matière est le verre des lanternes.
			piece.mesh.surface_set_material(surface, GLASS if surface == 1 else MATERIAL)
		_meshes[StringName(piece.name)] = piece.mesh
	for flame: Node3D in root.find_children("lantern_*", "Node3D", true, false):
		_flames[StringName(flame.get_parent().name)] = flame.position
	root.free()

