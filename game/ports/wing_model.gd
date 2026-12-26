class_name WingModel
extends RefCounted
## Pose le modèle d'une aile du port le long du rivage : le sol de chaque tronçon se courbe avec
## la côte (`quay_<tronçon>` au bord de l'eau, `court_<tronçon>` au deuxième rang), ses murs se
## tournent avec elle (`body_<tronçon>`, et `dock_<tronçon>` seulement au bord de l'eau).

const WALLS: Array[String] = ["body", "dock"]
const GROUNDS: Array[String] = ["quay", "court"]
## Visages du quai ouvert, dans l'ordre de `PortWing.face`.
const FACES: Array[String] = ["market", "fishing", "garden"]
## Le rivage est relevé à ce pas, puis partagé par tous les points voisins.
const STEP: float = 0.25
## De ce côté du port, l'aile est le miroir de son modèle.
const MIRRORED: int = -1


## Axes et origine d'un point du rivage : vers la mer, puis en s'éloignant du port.
class Frame:
	extends RefCounted
	var origin: Vector3
	var seaward: Vector3
	var along: Vector3


## `model` : l'aile, son chantier ou le détail d'un niveau, déjà dans la scène. `root` : la
## place de l'aile, qui a la taille et le sens du modèle.
static func follow(model: Node3D, root: Transform3D, wing: PortWing) -> void:
	var height: Vector3 = Vector3.UP * root.origin.y
	for part: Node in _parts_of(model, WALLS):
		var words: PackedStringArray = part.name.split("_")
		var piece := StringName(words[1])
		if (words.size() > 2 and words[2] != FACES[wing.face]) or (
			words[0] == WALLS[1] and piece not in wing.quay
		):
			part.free()
			continue
		var frame: Frame = _frame_at(wing, piece, wing.middles[piece])
		(part as Node3D).global_transform = Transform3D(
			Basis(frame.seaward, Vector3.UP, frame.along).scaled_local(
				Vector3.ONE * ModelScale.BUILDING
			), frame.origin + height
		)
	for part: Node in _parts_of(model, GROUNDS):
		var words: PackedStringArray = part.name.split("_")
		var piece := StringName(words[1])
		if (words[0] == GROUNDS[0]) != (piece in wing.quay):
			part.free()
			continue
		for ground: MeshInstance3D in part.find_children("*", "MeshInstance3D", true, false):
			ground.mesh = _bend(ground.mesh, root, wing, piece)
			ground.global_transform = root


static func _parts_of(model: Node3D, kinds: Array[String]) -> Array[Node]:
	var parts: Array[Node] = []
	for kind: String in kinds:
		parts.append_array(model.find_children(kind + "_*", "Node3D", true, false))
	return parts


## Les points du sol, un par un, à leur distance du port le long du rivage.
static func _bend(mesh: Mesh, root: Transform3D, wing: PortWing, piece: StringName) -> ArrayMesh:
	var bent := ArrayMesh.new()
	var into: Transform3D = root.affine_inverse()
	var stretch: float = wing.stretch if piece == &"wharf" else 1.0
	var frames: Dictionary[int, Frame] = {}
	for surface: int in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for index: int in points.size():
			var point: Vector3 = points[index] * ModelScale.BUILDING
			var distance: float = (wing.middles[piece] + point.z * stretch) / STEP
			var before: Frame = _shared(frames, wing, piece, floori(distance))
			var after: Frame = _shared(frames, wing, piece, floori(distance) + 1)
			var share: float = distance - floorf(distance)
			var seaward: Vector3 = before.seaward.lerp(after.seaward, share)
			var along: Vector3 = before.along.lerp(after.along, share)
			points[index] = into * (
				before.origin.lerp(after.origin, share) + seaward * point.x
				+ Vector3.UP * (point.y + root.origin.y)
			)
			var normal: Vector3 = normals[index]
			normals[index] = (into.basis * (
				seaward * normal.x + Vector3.UP * normal.y + along * normal.z
			)).normalized()
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		if wing.side == MIRRORED:
			arrays[Mesh.ARRAY_INDEX] = _turned_over(arrays[Mesh.ARRAY_INDEX])
		bent.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		bent.surface_set_material(surface, mesh.surface_get_material(surface))
	return bent


## Les mêmes triangles dans l'autre sens : un sol en miroir garde sa face vers le ciel.
static func _turned_over(indices: PackedInt32Array) -> PackedInt32Array:
	for corner: int in range(0, indices.size(), 3):
		var second: int = indices[corner + 1]
		indices[corner + 1] = indices[corner + 2]
		indices[corner + 2] = second
	return indices


static func _shared(
	frames: Dictionary[int, Frame], wing: PortWing, piece: StringName, step: int
) -> Frame:
	if not frames.has(step):
		frames[step] = _frame_at(wing, piece, step * STEP)
	return frames[step]


static func _frame_at(wing: PortWing, piece: StringName, distance: float) -> Frame:
	var frame := Frame.new()
	var line: Waterfront = wing.line_of(piece)
	var seaward: Vector2 = line.seaward_at(wing.side, distance)
	frame.origin = MapSpace.to_scene(line.at(wing.side, distance))
	frame.seaward = MapSpace.to_scene(seaward)
	frame.along = MapSpace.to_scene(seaward.rotated(wing.side * PI / 2.0))
	return frame
