class_name Perches
extends RefCounted
## Où un oiseau peut se poser sur un modèle sans flotter ni s'enfoncer.

## La cime d'un arbre commence à cette part de sa hauteur.
const CROWN: float = 0.7
## Un point au bout d'une palme vaut moins qu'un point plus bas au milieu de la cime.
const EDGE_COST: float = 0.8
## Perchoirs retenus pour une cime.
const MOST: int = 5
## Écart entre deux perchoirs, dans les unités du modèle.
const SPACING: float = 0.15

static var _crowns: Dictionary[PackedScene, PackedVector3Array] = {}


## Les meilleurs perchoirs d'un arbre, dans les unités du modèle.
static func on_tree(scene: PackedScene) -> PackedVector3Array:
	if not _crowns.has(scene):
		_crowns[scene] = _find_crown(_points_of(scene))
	return _crowns[scene]


## Le point le plus haut d'un modèle.
static func summit_of(scene: PackedScene) -> Vector3:
	var summit := Vector3.ZERO
	for point: Vector3 in _points_of(scene):
		if point.y > summit.y:
			summit = point
	return summit


static func _find_crown(points: Array[Vector3]) -> PackedVector3Array:
	var top: float = 0.0
	for point: Vector3 in points:
		top = maxf(top, point.y)
	var crown: Array[Vector3] = points.filter(
		func(point: Vector3) -> bool: return point.y > top * CROWN
	)
	var middle := Vector3.ZERO
	for point: Vector3 in crown:
		middle += point / crown.size()
	var worth: Callable = func(point: Vector3) -> float:
		return point.y - EDGE_COST * Vector2(point.x - middle.x, point.z - middle.z).length()
	crown.sort_custom(func(first: Vector3, second: Vector3) -> bool:
		return worth.call(first) > worth.call(second)
	)
	var perches: PackedVector3Array = []
	for point: Vector3 in crown:
		if perches.size() == MOST:
			break
		var is_apart: bool = Array(perches).all(
			func(other: Vector3) -> bool: return other.distance_to(point) > SPACING
		)
		if is_apart:
			perches.append(point)
	return perches


static func _points_of(scene: PackedScene) -> Array[Vector3]:
	var model: Node = scene.instantiate()
	var points: Array[Vector3] = []
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for surface: int in part.mesh.get_surface_count():
			for point: Vector3 in (
				part.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array
			):
				points.append(part.transform * point)
	model.free()
	return points
