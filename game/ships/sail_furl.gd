class_name SailFurl
extends RefCounted
## Prépare les voiles d'un modèle à se replier. Chaque point d'une voile apprend où il se
## range sur le bord qui la tient : vergue, corne, antenne ou étai. `cloth.gdshader` l'y mène.

## Une voile par ligne de l'image, les drapeaux étant sur la troisième.
const COLUMNS: float = 4.0
const ROWS: float = 3.0
const FLAGS_ROW: float = 2.0

## Par toile du modèle : la même avec les places de rangement.
static var _ready_meshes: Dictionary[Mesh, ArrayMesh] = {}


## Vrai si ce modèle a des voiles à replier.
static func prepare(cloth: MeshInstance3D) -> void:
	if not _ready_meshes.has(cloth.mesh):
		var made: ArrayMesh = _with_places(cloth.mesh)
		_ready_meshes[cloth.mesh] = made
		_ready_meshes[made] = made
	cloth.mesh = _ready_meshes[cloth.mesh]


static func _with_places(mesh: Mesh) -> ArrayMesh:
	var made := ArrayMesh.new()
	for surface: int in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(surface)
		arrays[Mesh.ARRAY_CUSTOM0] = _places(arrays)
		made.add_surface_from_arrays(
			Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
			Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		)
		made.surface_set_material(surface, mesh.surface_get_material(surface))
	return made


static func _places(arrays: Array) -> PackedFloat32Array:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var sails: PackedInt32Array = _sails(points.size(), arrays[Mesh.ARRAY_INDEX])
	# Par voile, puis par colonne : le point le plus près du bord qui la tient.
	var tops: Dictionary[Vector2i, int] = {}
	for index: int in points.size():
		var key: Vector2i = _column(sails[index], uvs[index])
		if not tops.has(key) or uvs[index].y < uvs[tops[key]].y:
			tops[key] = index
	var places: PackedFloat32Array = []
	places.resize(points.size() * 3)
	for index: int in points.size():
		var place: Vector3 = points[index]
		if uvs[index].y * ROWS < FLAGS_ROW:
			place = points[tops[_column(sails[index], uvs[index])]]
		places[index * 3] = place.x
		places[index * 3 + 1] = place.y
		places[index * 3 + 2] = place.z
	return places


static func _column(sail: int, uv: Vector2) -> Vector2i:
	return Vector2i(sail, roundi(uv.x * COLUMNS * 1000.0))


## Numéro de la voile de chaque point : ceux que des triangles relient.
static func _sails(count: int, triangles: PackedInt32Array) -> PackedInt32Array:
	var roots: PackedInt32Array = range(count)
	for corner: int in range(0, triangles.size(), 3):
		var first: int = _root(roots, triangles[corner])
		for other: int in [1, 2]:
			roots[_root(roots, triangles[corner + other])] = first
			first = _root(roots, first)
	for index: int in count:
		roots[index] = _root(roots, index)
	return roots


static func _root(roots: PackedInt32Array, index: int) -> int:
	while roots[index] != index:
		index = roots[index]
	return index
