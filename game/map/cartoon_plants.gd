class_name CartoonPlants
extends RefCounted
## Arbres, plantes et rochers du style cartoon : un dessin par espèce, sur un simple rectangle que
## le shader tourne vers la caméra. Mêmes noms que `Vegetation.MODELS`.

const MATERIAL: ShaderMaterial = preload("res://game/map/cartoon_plants.tres")
## Cases de la planche, dans l'ordre où `tools/models/cartoon_plants.py` les dessine, et côté de
## chacune dans le jeu, avant `Forest.PLANT_SCALE`.
const BIG: Dictionary[StringName, float] = {
	&"palm": 2.2, &"palm_leaning": 2.1, &"palm_royal": 3.0, &"palm_cluster": 2.35,
	&"fan_palm": 1.95, &"kapok": 3.8, &"jungle_tree": 2.5, &"fig": 2.35,
	&"island_tree": 2.6, &"mangrove": 1.9, &"acacia": 2.35, &"crag": 1.4,
}
const SMALL: Dictionary[StringName, float] = {
	&"banana": 1.3, &"fern": 0.9, &"anthurium": 0.7, &"calathea": 0.6, &"pachira": 1.05,
	&"bush": 1.0, &"flower_bush": 1.0, &"dry_bush": 0.95, &"agave": 0.6, &"grass": 0.6,
	&"dry_grass": 0.6, &"herbs": 0.55, &"wildflowers": 0.6, &"pebbles": 0.5, &"twigs": 0.7,
	&"rock": 1.0, &"mossy_rock": 1.0, &"coast_rock": 1.2, &"driftwood": 1.2,
}
const SHEET := Vector2(2048.0, 2304.0)
const BIG_CELL: float = 512.0
const SMALL_CELL: float = 256.0
const SMALL_TOP: float = 1536.0
## Hauteur du sol dans une case, à partir du bas.
const FOOT: float = 0.04
## Pied de l'arbre dans sa case, quand il n'est pas au milieu.
const ROOTS: Dictionary[StringName, float] = {&"palm_leaning": 0.254}


static func create_meshes() -> Dictionary[StringName, Mesh]:
	var meshes: Dictionary[StringName, Mesh] = {}
	for model: StringName in BIG:
		var rank: int = meshes.size()
		@warning_ignore("integer_division")
		var corner := Vector2(rank % 4, rank / 4) * BIG_CELL
		meshes[model] = _card(corner, BIG_CELL, BIG[model], ROOTS.get(model, 0.5))
	for model: StringName in SMALL:
		var rank: int = meshes.size() - BIG.size()
		@warning_ignore("integer_division")
		var corner := Vector2(rank % 8, rank / 8) * SMALL_CELL + Vector2(0.0, SMALL_TOP)
		meshes[model] = _card(corner, SMALL_CELL, SMALL[model], 0.5)
	return meshes


## `side` : côté dans le jeu. `root` : place du pied dans la largeur de la case.
static func _card(corner: Vector2, cell: float, side: float, root: float) -> ArrayMesh:
	var points: PackedVector3Array = []
	var places: PackedVector2Array = []
	for spot: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		points.append(Vector3(spot.x - root, 1.0 - spot.y - FOOT, 0.0) * side)
		# Un demi-pixel de marge : la case voisine ne déborde pas.
		places.append((corner + Vector2(0.5, 0.5) + spot * (cell - 1.0)) / SHEET)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = places
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	# Le rectangle tourne sur son pied et s'étire en hauteur : cette boîte le contient toujours.
	mesh.custom_aabb = AABB(Vector3(-side, -side * 0.2, -side), Vector3(2.0, 1.8, 2.0) * side)
	return mesh
