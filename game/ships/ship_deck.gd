class_name ShipDeck
extends RefCounted
## Pont d'un navire : où ses marins marchent et travaillent. `tools/models/decks.js` l'a
## tracé dans le modèle, hors des mâts, des canons et du bord. Lu une fois par modèle.

enum Post { HELM, ROPE, LOOKOUT, LARBOARD_GUN, STARBOARD_GUN }

const POST_NAMES: Dictionary[String, Post] = {
	"helm": Post.HELM,
	"rope": Post.ROPE,
	"lookout": Post.LOOKOUT,
	"larboard": Post.LARBOARD_GUN,
	"starboard": Post.STARBOARD_GUN,
}


class Station:
	extends RefCounted
	## Poste de travail : point du pont et direction du regard.
	var point: int
	var yaw: float


static var _decks: Dictionary[String, ShipDeck] = {}

## Taille d'un marin, en unités du modèle.
var sailor_size: float = 0.6
## Parcours des gabiers : les deux bouts de chaque moitié de vergue.
var yards: Array[PackedVector3Array] = []
var _graph := AStar3D.new()
var _stations: Dictionary[Post, Array] = {}
## Points de chaque pont. Une dunette sans échelle a ses propres marins.
var _floors: Array[PackedInt64Array] = []
var _floor_of: PackedInt32Array = []


## `model` : navire tout juste créé, encore sans marins.
static func of(model: Node3D) -> ShipDeck:
	var key: String = model.scene_file_path
	if not _decks.has(key):
		_decks[key] = ShipDeck.new(model)
	return _decks[key]


func _init(model: Node3D) -> void:
	for post: Post in POST_NAMES.values():
		_stations[post] = []
	var drawing: MeshInstance3D = model.find_child("deck", true, false)
	var arrays: Array = drawing.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var links: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	_graph.reserve_space(points.size())
	for index: int in points.size():
		_graph.add_point(index, points[index])
	for index: int in range(0, links.size(), 2):
		_graph.connect_points(links[index], links[index + 1])
	_find_floors()
	sailor_size = (model.find_child("sailor", true, false) as Node3D).scale.y
	var ends: PackedVector3Array = []
	for mark: Node3D in model.find_children("post_*", "Node3D", true, false):
		var kind: String = mark.name.get_slice("_", 1)
		if kind == "yard":
			ends.append(mark.position)
			continue
		var station := Station.new()
		station.point = _graph.get_closest_point(mark.position)
		station.yaw = mark.rotation.y
		_stations[POST_NAMES[kind]].append(station)
	for index: int in range(0, ends.size(), 2):
		yards.append(PackedVector3Array([ends[index], ends[index + 1]]))


func size() -> int:
	return _graph.get_point_count()


func position_of(point: int) -> Vector3:
	return _graph.get_point_position(point)


## Postes de ce genre sur le même pont que `from`.
func stations(post: Post, from: int) -> Array[Station]:
	var found: Array[Station] = []
	for station: Station in _stations[post]:
		if _floor_of[station.point] == _floor_of[from]:
			found.append(station)
	return found


func random_point(from: int) -> int:
	var points: PackedInt64Array = _floors[_floor_of[from]]
	return points[randi() % points.size()]


func path(from: int, to: int) -> PackedVector3Array:
	return _graph.get_point_path(from, to)


## Répartit `count` marins sur les ponts, selon leur surface.
func crew_places(count: int) -> PackedInt32Array:
	var places: PackedInt32Array = []
	var helm: Array = _stations[Post.HELM]
	if not helm.is_empty():
		places.append((helm[0] as Station).point)
	for rank: int in range(places.size(), count):
		places.append((rank * 7919 + 13) % size())
	return places


## Distance d'un point du navire au passage le plus proche.
func distance_to(place: Vector3) -> float:
	return place.distance_to(_graph.get_closest_position_in_segment(place))


func _find_floors() -> void:
	_floor_of.resize(size())
	_floor_of.fill(-1)
	for start: int in size():
		if _floor_of[start] >= 0:
			continue
		var reached: PackedInt64Array = [start]
		_floor_of[start] = _floors.size()
		var next: int = 0
		while next < reached.size():
			for neighbour: int in _graph.get_point_connections(reached[next]):
				if _floor_of[neighbour] < 0:
					_floor_of[neighbour] = _floors.size()
					reached.append(neighbour)
			next += 1
		_floors.append(reached)
