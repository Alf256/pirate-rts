class_name Vegetation
extends Node3D
## Arbres, plantes basses, rochers et falaises d'un carré de terre, selon son paysage. Un
## carré hors de l'écran n'est pas dessiné. Les arbres viennent de `Forest`, ne
## tombent que sous la hache et repoussent ; le reste s'écarte devant ce qui est bâti.

## Écart moyen entre deux plantes basses.
const PLANT_SPACING: float = 2.4
## Un pan de falaise déborde d'autant autour de son pied.
const CLIFF_BREADTH: float = 4.0

const MATERIAL: ShaderMaterial = preload("res://assets/models/foliage.tres")
const MODELS: Dictionary[StringName, PackedScene] = {
	&"palm": preload("res://assets/models/palm.glb"),
	&"palm_leaning": preload("res://assets/models/palm_leaning.glb"),
	&"palm_royal": preload("res://assets/models/palm_royal.glb"),
	&"palm_cluster": preload("res://assets/models/palm_cluster.glb"),
	&"fan_palm": preload("res://assets/models/fan_palm.glb"),
	&"kapok": preload("res://assets/models/kapok.glb"),
	&"jungle_tree": preload("res://assets/models/jungle_tree.glb"),
	&"fig": preload("res://assets/models/fig.glb"),
	&"mangrove": preload("res://assets/models/mangrove.glb"),
	&"acacia": preload("res://assets/models/acacia.glb"),
	&"banana": preload("res://assets/models/banana.glb"),
	&"fern": preload("res://assets/models/fern.glb"),
	&"anthurium": preload("res://assets/models/anthurium.glb"),
	&"calathea": preload("res://assets/models/calathea.glb"),
	&"pachira": preload("res://assets/models/pachira.glb"),
	&"island_tree": preload("res://assets/models/island_tree.glb"),
	&"bush": preload("res://assets/models/bush.glb"),
	&"flower_bush": preload("res://assets/models/flower_bush.glb"),
	&"dry_bush": preload("res://assets/models/dry_bush.glb"),
	&"agave": preload("res://assets/models/agave.glb"),
	&"grass": preload("res://assets/models/grass.glb"),
	&"dry_grass": preload("res://assets/models/dry_grass.glb"),
	&"herbs": preload("res://assets/models/herbs.glb"),
	&"wildflowers": preload("res://assets/models/wildflowers.glb"),
	&"pebbles": preload("res://assets/models/pebbles.glb"),
	&"twigs": preload("res://assets/models/twigs.glb"),
	&"rock": preload("res://assets/models/rock.glb"),
	&"mossy_rock": preload("res://assets/models/mossy_rock.glb"),
	&"crag": preload("res://assets/models/crag.glb"),
	&"coast_rock": preload("res://assets/models/coast_rock.glb"),
	&"driftwood": preload("res://assets/models/driftwood.glb"),
	&"cliff_1": preload("res://assets/models/cliff_1.glb"),
	&"cliff_2": preload("res://assets/models/cliff_2.glb"),
	&"cliff_3": preload("res://assets/models/cliff_3.glb"),
	&"cliff_4": preload("res://assets/models/cliff_4.glb"),
}
## Trop basses pour que leur ombre se voie.
const FLAT_PLANTS: Array[StringName] = [
	&"grass", &"dry_grass", &"fern", &"agave", &"anthurium", &"calathea",
	&"herbs", &"wildflowers", &"pebbles", &"twigs",
]
## Silhouettes simplifiées des espèces hautes, pour la vue de loin.
const FAR_MODELS: Dictionary[StringName, PackedScene] = {
	&"palm": preload("res://assets/models/palm_far.glb"),
	&"palm_leaning": preload("res://assets/models/palm_leaning_far.glb"),
	&"palm_royal": preload("res://assets/models/palm_royal_far.glb"),
	&"palm_cluster": preload("res://assets/models/palm_cluster_far.glb"),
	&"fan_palm": preload("res://assets/models/fan_palm_far.glb"),
	&"kapok": preload("res://assets/models/kapok_far.glb"),
	&"jungle_tree": preload("res://assets/models/jungle_tree_far.glb"),
	&"fig": preload("res://assets/models/fig_far.glb"),
	&"island_tree": preload("res://assets/models/island_tree_far.glb"),
	&"mangrove": preload("res://assets/models/mangrove_far.glb"),
	&"acacia": preload("res://assets/models/acacia_far.glb"),
	&"rock": preload("res://assets/models/rock_far.glb"),
	&"mossy_rock": preload("res://assets/models/mossy_rock_far.glb"),
	&"crag": preload("res://assets/models/crag_far.glb"),
	&"coast_rock": preload("res://assets/models/coast_rock_far.glb"),
	&"driftwood": preload("res://assets/models/driftwood_far.glb"),
	&"cliff_1": preload("res://assets/models/cliff_1_far.glb"),
	&"cliff_2": preload("res://assets/models/cliff_2_far.glb"),
	&"cliff_3": preload("res://assets/models/cliff_3_far.glb"),
	&"cliff_4": preload("res://assets/models/cliff_4_far.glb"),
}
## Part des places occupées par chaque plante basse ; le reste est vide.
const PLANTS: Dictionary[int, Dictionary] = {
	Landscape.Kind.BEACH: {&"grass": 0.16, &"bush": 0.05, &"agave": 0.02},
	Landscape.Kind.PALMS: {
		&"fern": 0.1, &"banana": 0.05, &"bush": 0.05, &"flower_bush": 0.02, &"calathea": 0.03,
		&"agave": 0.02, &"grass": 0.2,
	},
	Landscape.Kind.JUNGLE: {
		&"fern": 0.17, &"anthurium": 0.06, &"calathea": 0.05, &"pachira": 0.04, &"banana": 0.11,
		&"bush": 0.06, &"flower_bush": 0.04, &"grass": 0.08,
	},
	Landscape.Kind.MEADOW: {&"grass": 0.45, &"fern": 0.02, &"flower_bush": 0.015},
	Landscape.Kind.SAVANNA: {&"dry_grass": 0.42, &"dry_bush": 0.03, &"agave": 0.04},
	Landscape.Kind.MANGROVE: {&"grass": 0.12, &"fern": 0.05},
	Landscape.Kind.CLIFF: {&"grass": 0.15, &"dry_grass": 0.1},
}

static var _meshes: Dictionary[StringName, Mesh] = {}
static var _far_meshes: Dictionary[StringName, Mesh] = {}

var _low_plants: Array[MultiMeshInstance3D] = []
var _tall_plants: Dictionary[MultiMeshInstance3D, StringName] = {}
## Où se trouve chaque plante encore debout. Les arbres sont à part.
var _places: Dictionary[MultiMeshInstance3D, PackedVector2Array] = {}
## De même pour les pans de falaise et leurs blocs, qui s'ouvrent seulement devant une route ou un bâtiment.
var _cliffs: Dictionary[MultiMeshInstance3D, PackedVector2Array] = {}
## Rang dans la forêt de chaque arbre encore debout, dans l'ordre où il est dessiné.
var _trees: Dictionary[MultiMeshInstance3D, PackedInt32Array] = {}
## Premier et dernier rang des arbres de chaque espèce, debout ou non.
var _ranges: Dictionary[MultiMeshInstance3D, Vector2i] = {}
var _tile: Rect2
## Ses arbres ont tous un rang entre ces deux-là.
var _first_tree: int = Forest.NO_TREE
var _last_tree: int = Forest.NO_TREE


## À appeler avant `grow`.
static func load_models() -> void:
	if _meshes.is_empty():
		for model: StringName in MODELS:
			_meshes[model] = _mesh_of(MODELS[model])
		for model: StringName in FAR_MODELS:
			_far_meshes[model] = _mesh_of(FAR_MODELS[model])


func grow(forest: Forest, grove: Forest.Grove) -> void:
	_tile = grove.area
	for model: StringName in grove.trees:
		var ranks: PackedInt32Array = grove.trees[model]
		var trees: MultiMeshInstance3D = _plant(
			model, Array(ranks).map(func(tree: int) -> Transform3D: return forest.place_of(tree))
		)
		_places.erase(trees)
		_trees[trees] = ranks.duplicate()
		_ranges[trees] = Vector2i(ranks[0], ranks[-1])
		_first_tree = ranks[0] if _first_tree < 0 else mini(_first_tree, ranks[0])
		_last_tree = maxi(_last_tree, ranks[-1])
		_tall_plants[trees] = model
	for model: StringName in grove.decor:
		_tall_plants[_plant(model, grove.decor[model])] = model
	var random := RandomNumberGenerator.new()
	random.seed = hash(grove.area.end)
	var plants: Dictionary[StringName, Array] = Forest.sow(grove, random, PLANTS, PLANT_SPACING, true)
	for model: StringName in plants:
		_low_plants.append(_plant(model, plants[model]))
	var cliffs: Dictionary[StringName, Array] = Cliffs.places(grove.relief, grove.area, random)
	for model: StringName in cliffs:
		var rocks: MultiMeshInstance3D = _plant(model, cliffs[model])
		_tall_plants[rocks] = model
		_cliffs[rocks] = _places[rocks]
		_places.erase(rocks)


## Fait disparaître cet arbre. Renvoie faux s'il ne pousse pas ici.
func fell(tree: int, is_seen: bool) -> bool:
	if tree < _first_tree or tree > _last_tree:
		return false
	for trees: MultiMeshInstance3D in _trees:
		var index: int = _trees[trees].find(tree)
		if index < 0:
			continue
		var ranks: PackedInt32Array = _trees[trees]
		var last: int = ranks.size() - 1
		if is_seen:
			var falling := FallingTree.new()
			add_child(falling)
			falling.fall(trees.multimesh.mesh, MATERIAL, trees.multimesh.get_instance_transform(index))
		_uproot(trees, index, last)
		ranks[index] = ranks[last]
		ranks.resize(last)
		_trees[trees] = ranks
		return true
	return false


## Montre cet arbre à `place`, plus petit tant qu'il grandit. Renvoie faux s'il ne pousse
## pas ici.
func grow_back(tree: int, place: Transform3D) -> bool:
	if tree < _first_tree or tree > _last_tree:
		return false
	for trees: MultiMeshInstance3D in _trees:
		if tree < _ranges[trees].x or tree > _ranges[trees].y:
			continue
		var ranks: PackedInt32Array = _trees[trees]
		var index: int = ranks.find(tree)
		if index < 0:
			index = ranks.size()
			ranks.append(tree)
			_trees[trees] = ranks
			trees.multimesh.visible_instance_count = ranks.size()
		trees.multimesh.set_instance_transform(index, place)
		return true
	return false


## Pose cet arbre à cette hauteur. Renvoie faux s'il ne pousse pas ici.
func settle(tree: int, height: float) -> bool:
	if tree < _first_tree or tree > _last_tree:
		return false
	for trees: MultiMeshInstance3D in _trees:
		var index: int = _trees[trees].find(tree)
		if index >= 0:
			var place: Transform3D = trees.multimesh.get_instance_transform(index)
			place.origin.y = height
			trees.multimesh.set_instance_transform(index, place)
			return true
	return false


## Écarte tout ce qui pousse dans ce rayon, sauf les arbres.
func clear(center: Vector2, radius: float) -> void:
	_clear(_places, center, radius)


## Retire les pans de falaise dressés ici : une route ou un bâtiment prend leur place.
func break_cliffs(center: Vector2, radius: float) -> void:
	_clear(_cliffs, center, radius + CLIFF_BREADTH)


func _clear(
	standing_places: Dictionary[MultiMeshInstance3D, PackedVector2Array], center: Vector2,
	radius: float
) -> void:
	if not _tile.grow(radius).has_point(center):
		return
	for plants: MultiMeshInstance3D in standing_places:
		var places: PackedVector2Array = standing_places[plants]
		var standing: int = places.size()
		for index: int in range(standing - 1, -1, -1):
			if places[index].distance_squared_to(center) < radius * radius:
				standing -= 1
				places[index] = places[standing]
				_uproot(plants, index, standing)
		if standing < places.size():
			places.resize(standing)
			standing_places[plants] = places


## La dernière plante debout prend la place `index` : seules les premières sont
## dessinées.
static func _uproot(plants: MultiMeshInstance3D, index: int, last: int) -> void:
	plants.multimesh.set_instance_transform(index, plants.multimesh.get_instance_transform(last))
	plants.multimesh.visible_instance_count = last


## De loin, l'herbe et les fougères ne se distinguent plus, et une silhouette
## suffit pour les arbres.
func show_details(has_low_plants: bool, has_fine_trees: bool) -> void:
	for plants: MultiMeshInstance3D in _low_plants:
		plants.visible = has_low_plants
	for plants: MultiMeshInstance3D in _tall_plants:
		var model: StringName = _tall_plants[plants]
		var is_simple: bool = not has_fine_trees and _far_meshes.has(model)
		plants.multimesh.mesh = _far_meshes[model] if is_simple else _meshes[model]


func _plant(model: StringName, places: Array) -> MultiMeshInstance3D:
	var plants: MultiMeshInstance3D = stand(model, places)
	var points: PackedVector2Array = []
	for place: Transform3D in places:
		points.append(Vector2(place.origin.x, place.origin.z))
	add_child(plants)
	_places[plants] = points
	return plants


## Dessine d'un coup toutes les plantes d'un même modèle. À appeler après `load_models`.
static func stand(model: StringName, places: Array) -> MultiMeshInstance3D:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = _meshes[model]
	multimesh.instance_count = places.size()
	for index: int in places.size():
		multimesh.set_instance_transform(index, places[index])
	var plants := MultiMeshInstance3D.new()
	plants.multimesh = multimesh
	plants.material_override = MATERIAL
	if model in FLAT_PLANTS:
		plants.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return plants


static func _mesh_of(scene: PackedScene) -> Mesh:
	var root: Node = scene.instantiate()
	var mesh: Mesh = (
		root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	).mesh
	root.free()
	return mesh
