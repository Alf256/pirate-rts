class_name CartoonPlants
extends RefCounted
## Arbres, plantes et rochers du style cartoon : un dessin par espèce, sur un simple rectangle que
## le shader tourne vers la caméra. Mêmes noms que `Vegetation.MODELS`, plus les cultures sauvages.

const MATERIAL: ShaderMaterial = preload("res://game/map/cartoon_plants.tres")
## Cases de la planche, dans l'ordre où `tools/models/cartoon_plants.py` les dessine, et côté de
## chacune dans le jeu, avant `Forest.PLANT_SCALE`.
const BIG: Dictionary[StringName, float] = {
	&"palm": 2.2, &"palm_leaning": 2.1, &"palm_royal": 3.0, &"palm_cluster": 2.35,
	&"fan_palm": 1.95, &"kapok": 3.8, &"jungle_tree": 2.5, &"fig": 2.35,
	&"island_tree": 2.6, &"mangrove": 1.9, &"acacia": 2.35, &"crag": 1.4,
}
const SMALL: Dictionary[StringName, float] = {
	&"banana": 1.3, &"fern": 0.9, &"anthurium": 0.9, &"calathea": 0.85, &"pachira": 1.05,
	&"bush": 1.0, &"flower_bush": 1.0, &"dry_bush": 0.95, &"agave": 0.8, &"grass": 0.9,
	&"dry_grass": 0.85, &"herbs": 0.8, &"wildflowers": 0.9, &"pebbles": 0.5, &"twigs": 0.7,
	&"rock": 1.0, &"mossy_rock": 1.0, &"coast_rock": 1.2, &"driftwood": 1.2, &"maize": 2.4,
	&"spices": 2.3,
}
## Ce qui pousse sur chaque terre fertile, tant qu'elle est sauvage.
const WILD_CROPS: Dictionary[int, StringName] = {Goods.FOOD: &"maize", Goods.SPICES: &"spices"}
const FIELD_ROWS: int = 2
const ROW_GAP: float = 1.95
const PLANT_GAP: float = 2.0
const FIELD_REACH: float = 5.6
const SHEET := Vector2(2048.0, 2304.0)
const BIG_CELL: float = 512.0
const SMALL_CELL: float = 256.0
const SMALL_TOP: float = 1536.0
## Hauteur du sol dans une case, à partir du bas.
const FOOT: float = 0.04
## Pied de l'arbre dans sa case, quand il n'est pas au milieu.
const ROOTS: Dictionary[StringName, float] = {&"palm_leaning": 0.254}


## Un champ sauvage : des plants en quinconce, un peu dérangés, dans un ovale.
static func create_field(goods: int) -> MultiMeshInstance3D:
	var random := RandomNumberGenerator.new()
	random.seed = goods
	var places: Array[Transform3D] = []
	for row: int in range(-FIELD_ROWS, FIELD_ROWS + 1):
		for column: int in range(-3, 4):
			var place := Vector3(
				(column + 0.5 * absi(row % 2)) * PLANT_GAP + random.randf_range(-0.45, 0.45), 0.0,
				row * ROW_GAP + random.randf_range(-0.4, 0.4)
			)
			if place.length() < FIELD_REACH:
				places.append(Transform3D(
					Basis.from_scale(Vector3.ONE * random.randf_range(0.85, 1.12)), place
				))
	var plants := MultiMesh.new()
	plants.transform_format = MultiMesh.TRANSFORM_3D
	plants.mesh = create_meshes()[WILD_CROPS[goods]]
	plants.instance_count = places.size()
	for index: int in places.size():
		plants.set_instance_transform(index, places[index])
	var field := MultiMeshInstance3D.new()
	field.multimesh = plants
	field.material_override = MATERIAL
	field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return field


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
