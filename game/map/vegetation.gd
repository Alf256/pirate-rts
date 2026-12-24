class_name Vegetation
extends Node3D
## Arbres, plantes basses, rochers et falaises d'un carré de terre, selon son paysage. Un
## carré hors de l'écran n'est pas dessiné. Les colons les coupent en défrichant
## et sur leur passage. Purement visuel.

const TILE: float = 60.0
## Écart moyen entre deux arbres de la forêt vierge, puis entre deux plantes basses.
const TREE_SPACING: float = 1.75
const PLANT_SPACING: float = 1.5
## Laissé libre au départ : juste la place du port, puis du gisement. Les colons
## défrichent le reste.
const CLEARING: float = 4.5
const DEPOSIT_CLEARING: float = 5.0
## Un troupeau tourne autour de son gisement.
const HERD_CLEARING: float = Herd.OUTER_RADIUS + 1.0
## Rien ne pousse au pied d'une falaise.
const CLIFF_CLEARING: float = 2.5
const LOWEST_GROUND: float = -0.6
## Les arbres s'éclaircissent sur cette part d'humidité à la lisière.
const FOREST_EDGE: float = 0.05

const MATERIAL: ShaderMaterial = preload("res://assets/models/foliage.tres")
const MODELS: Dictionary[StringName, PackedScene] = {
	&"palm": preload("res://assets/models/palm.glb"),
	&"palm_leaning": preload("res://assets/models/palm_leaning.glb"),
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
]
## Silhouettes simplifiées des espèces hautes, pour la vue de loin.
const FAR_MODELS: Dictionary[StringName, PackedScene] = {
	&"palm": preload("res://assets/models/palm_far.glb"),
	&"palm_leaning": preload("res://assets/models/palm_leaning_far.glb"),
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
## Part des places occupées par chaque espèce ; le reste est vide.
const TREES: Dictionary[int, Dictionary] = {
	Landscape.Kind.BEACH: {
		&"palm": 0.16, &"palm_leaning": 0.07, &"bush": 0.05, &"coast_rock": 0.012,
		&"driftwood": 0.014,
	},
	Landscape.Kind.JUNGLE: {
		&"jungle_tree": 0.29, &"fig": 0.2, &"island_tree": 0.18, &"kapok": 0.09, &"palm": 0.09,
		&"mossy_rock": 0.018,
	},
	Landscape.Kind.MEADOW: {
		&"jungle_tree": 0.11, &"island_tree": 0.11, &"palm": 0.11, &"fig": 0.05,
		&"flower_bush": 0.05, &"bush": 0.07, &"rock": 0.008,
	},
	Landscape.Kind.SAVANNA: {&"acacia": 0.3, &"dry_bush": 0.16, &"rock": 0.018, &"crag": 0.004},
	Landscape.Kind.MANGROVE: {&"mangrove": 0.62},
	Landscape.Kind.CLIFF: {&"crag": 0.09, &"rock": 0.12, &"bush": 0.1},
}
const PLANTS: Dictionary[int, Dictionary] = {
	Landscape.Kind.BEACH: {&"grass": 0.16, &"bush": 0.05, &"agave": 0.02},
	Landscape.Kind.JUNGLE: {
		&"fern": 0.17, &"anthurium": 0.06, &"calathea": 0.05, &"pachira": 0.04, &"banana": 0.06,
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
## Où se trouve chaque plante encore debout.
var _places: Dictionary[MultiMeshInstance3D, PackedVector2Array] = {}
var _tile: Rect2


## À appeler avant `grow`.
static func load_models() -> void:
	if _meshes.is_empty():
		for model: StringName in MODELS:
			_meshes[model] = _mesh_of(MODELS[model])
		for model: StringName in FAR_MODELS:
			_far_meshes[model] = _mesh_of(FAR_MODELS[model])


## Carrés de terre d'une île.
static func tiles(island: IslandMesh) -> Array[Rect2]:
	var found: Array[Rect2] = []
	var area: Rect2 = island.area()
	for column: int in ceili(area.size.x / TILE):
		for row: int in ceili(area.size.y / TILE):
			var tile := Rect2(
				area.position + Vector2(column, row) * TILE, Vector2.ONE * TILE
			).intersection(area)
			if island.has_land(tile):
				found.append(tile)
	return found


## Rien ne pousse à moins du rayon que `clearings` donne à chaque point.
func grow(island: IslandMesh, tile: Rect2, clearings: Dictionary[Vector2, float]) -> void:
	_tile = tile
	var random := RandomNumberGenerator.new()
	random.seed = hash(tile.position)
	var near: Dictionary[Vector2, float] = _near(clearings, tile)
	var trees: Dictionary[StringName, Array] = _sow(
		island, tile, near, random, TREES, TREE_SPACING
	)
	for model: StringName in trees:
		_tall_plants[_plant(model, trees[model])] = model
	var plants: Dictionary[StringName, Array] = _sow(
		island, tile, near, random, PLANTS, PLANT_SPACING
	)
	for model: StringName in plants:
		_low_plants.append(_plant(model, plants[model]))
	var cliffs: Dictionary[StringName, Array] = Cliffs.places(island, tile, random)
	for places: Array in cliffs.values():
		for place: Transform3D in places:
			clear(Vector2(place.origin.x, place.origin.z), CLIFF_CLEARING)
	for model: StringName in cliffs:
		var rocks: MultiMeshInstance3D = _plant(model, cliffs[model])
		_tall_plants[rocks] = model
		# On ne défriche pas une falaise.
		_places.erase(rocks)


## Coupe tout ce qui pousse dans ce rayon.
func clear(center: Vector2, radius: float) -> void:
	if not _tile.grow(radius).has_point(center):
		return
	for plants: MultiMeshInstance3D in _places:
		var places: PackedVector2Array = _places[plants]
		var standing: int = places.size()
		for index: int in range(standing - 1, -1, -1):
			if places[index].distance_squared_to(center) < radius * radius:
				# La dernière prend sa place : seules les premières sont dessinées.
				standing -= 1
				places[index] = places[standing]
				plants.multimesh.set_instance_transform(
					index, plants.multimesh.get_instance_transform(standing)
				)
		if standing < places.size():
			places.resize(standing)
			_places[plants] = places
			plants.multimesh.visible_instance_count = standing


## De loin, l'herbe et les fougères ne se distinguent plus, et une silhouette
## suffit pour les arbres.
func show_details(has_low_plants: bool, has_fine_trees: bool) -> void:
	for plants: MultiMeshInstance3D in _low_plants:
		plants.visible = has_low_plants
	for plants: MultiMeshInstance3D in _tall_plants:
		var model: StringName = _tall_plants[plants]
		var is_simple: bool = not has_fine_trees and _far_meshes.has(model)
		plants.multimesh.mesh = _far_meshes[model] if is_simple else _meshes[model]


func _sow(
	island: IslandMesh, tile: Rect2, clearings: Dictionary[Vector2, float],
	random: RandomNumberGenerator, species: Dictionary[int, Dictionary], spacing: float
) -> Dictionary[StringName, Array]:
	var places: Dictionary[StringName, Array] = {}
	var most_crowded: float = 0.0
	for shares: Dictionary in species.values():
		most_crowded = maxf(most_crowded, shares.values().reduce(
			func(sum: float, share: float) -> float: return sum + share
		))
	for column: int in floori(tile.size.x / spacing):
		for row: int in floori(tile.size.y / spacing):
			var draw: float = random.randf()
			if draw > most_crowded:
				continue
			# Une place par case, à un endroit au hasard : ni rangées, ni paquets.
			var point: Vector2 = tile.position + spacing * Vector2(
				column + random.randf(), row + random.randf()
			)
			var height: float = island.height_at(point)
			if height < LOWEST_GROUND:
				continue
			var kind: Landscape.Kind = Landscape.kind_at(point, height, island.slope_at(point))
			if kind == Landscape.Kind.JUNGLE:
				draw /= smoothstep(
					-0.2, 1.0,
					(Landscape.moisture(point) - Landscape.JUNGLE_MOISTURE) / FOREST_EDGE
				)
			var model: StringName = _pick(species[kind], draw)
			if model.is_empty() or _is_inside(point, clearings):
				continue
			var turn := Basis(Vector3.UP, random.randf() * TAU).scaled(
				Vector3.ONE * random.randf_range(0.8, 1.25)
			)
			places.get_or_add(model, []).append(
				Transform3D(turn, Vector3(point.x, height, point.y))
			)
	return places


static func _pick(shares: Dictionary, draw: float) -> StringName:
	for model: StringName in shares:
		draw -= shares[model]
		if draw < 0.0:
			return model
	return &""


## Celles qui touchent ce carré : inutile de comparer chaque plante à toute la carte.
static func _near(
	clearings: Dictionary[Vector2, float], tile: Rect2
) -> Dictionary[Vector2, float]:
	var near: Dictionary[Vector2, float] = {}
	for clearing: Vector2 in clearings:
		if tile.grow(clearings[clearing] * 1.45).has_point(clearing):
			near[clearing] = clearings[clearing]
	return near


## La lisière est irrégulière, mais jamais plus proche que le rayon demandé.
static func _is_inside(point: Vector2, clearings: Dictionary[Vector2, float]) -> bool:
	for clearing: Vector2 in clearings:
		var radius: float = clearings[clearing]
		var distance: float = point.distance_to(clearing)
		if distance < radius * 1.45 and distance < radius * (1.0 + Landscape.ripple(point)):
			return true
	return false


func _plant(model: StringName, places: Array) -> MultiMeshInstance3D:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = _meshes[model]
	multimesh.instance_count = places.size()
	var points: PackedVector2Array = []
	for place: Transform3D in places:
		multimesh.set_instance_transform(points.size(), place)
		points.append(Vector2(place.origin.x, place.origin.z))
	var plants := MultiMeshInstance3D.new()
	plants.multimesh = multimesh
	plants.material_override = MATERIAL
	if model in FLAT_PLANTS:
		plants.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plants)
	_places[plants] = points
	return plants


static func _mesh_of(scene: PackedScene) -> Mesh:
	var root: Node = scene.instantiate()
	var mesh: Mesh = (
		root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	).mesh
	root.free()
	return mesh
