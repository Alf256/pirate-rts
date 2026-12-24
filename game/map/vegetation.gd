class_name Vegetation
extends Node3D
## Arbres, palmiers et rochers semés sur une île. Regroupés par carrés, pour ne
## dessiner que ceux qui sont à l'écran. Purement visuel.

const TILE: float = 60.0
const SPACING: float = 3.2
## Taille moyenne, avant `ModelScale.PLANT`.
const TREE_SIZE: float = 1.7
const ROCK_SIZE: float = 0.8
## Laissé libre autour des ports et des emplacements, puis des gisements.
const CLEARING: float = 14.5
const DEPOSIT_CLEARING: float = 6.0
## Un troupeau tourne autour de son gisement.
const HERD_CLEARING: float = Herd.OUTER_RADIUS + 1.0

const MODELS: Dictionary[StringName, PackedScene] = {
	&"palm": preload("res://assets/models/palm.glb"),
	&"tree": preload("res://assets/models/tree.glb"),
	&"bush": preload("res://assets/models/bush.glb"),
	&"rock": preload("res://assets/models/rock.glb"),
}


## `clearings` donne le rayon à laisser libre autour de chaque point.
func grow(island: IslandMesh, clearings: Dictionary[Vector2, float], random_seed: int) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = random_seed
	var area: Rect2 = island.area()
	for column: int in ceili(area.size.x / TILE):
		for row: int in ceili(area.size.y / TILE):
			var tile := Rect2(area.position + Vector2(column, row) * TILE, Vector2.ONE * TILE)
			_grow_tile(island, tile.intersection(area), _near(clearings, tile), random)


func _grow_tile(
	island: IslandMesh, tile: Rect2, clearings: Dictionary[Vector2, float],
	random: RandomNumberGenerator
) -> void:
	var places: Dictionary[StringName, Array] = {}
	var count: int = roundi(tile.get_area() / (SPACING * SPACING))
	for _attempt: int in count:
		var point: Vector2 = tile.position + Vector2(random.randf(), random.randf()) * tile.size
		var height: float = island.height_at(point)
		var model: StringName = _model_for(height, random.randf())
		if model.is_empty() or _is_cleared(point, clearings):
			continue
		var size: float = random.randf_range(0.8, 1.25) * ModelScale.PLANT * (
			ROCK_SIZE if model == &"rock" else TREE_SIZE
		)
		var turn := Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * size)
		places.get_or_add(model, []).append(
			Transform3D(turn, Vector3(point.x, height - 0.15, point.y))
		)
	for model: StringName in places:
		_plant(model, places[model])


## Celles qui touchent ce carré : inutile de comparer chaque plante à toute la carte.
static func _near(
	clearings: Dictionary[Vector2, float], tile: Rect2
) -> Dictionary[Vector2, float]:
	var near: Dictionary[Vector2, float] = {}
	for clearing: Vector2 in clearings:
		if tile.grow(clearings[clearing]).has_point(clearing):
			near[clearing] = clearings[clearing]
	return near


static func _model_for(height: float, draw: float) -> StringName:
	if height < -0.6:
		return &""
	if height < 0.6:
		return &"rock" if draw < 0.1 else &""
	if height < 3.2:
		return &"palm" if draw < 0.4 else (&"bush" if draw < 0.65 else &"")
	return &"tree" if draw < 0.6 else (&"bush" if draw < 0.85 else &"palm")


static func _is_cleared(point: Vector2, clearings: Dictionary[Vector2, float]) -> bool:
	for clearing: Vector2 in clearings:
		if point.distance_to(clearing) < clearings[clearing]:
			return true
	return false


func _plant(model: StringName, places: Array) -> void:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = _mesh_of(MODELS[model])
	multimesh.instance_count = places.size()
	for index: int in places.size():
		multimesh.set_instance_transform(index, places[index])
	var plants := MultiMeshInstance3D.new()
	plants.multimesh = multimesh
	add_child(plants)


static func _mesh_of(scene: PackedScene) -> Mesh:
	var root: Node = scene.instantiate()
	var found: MeshInstance3D = root.find_children("*", "MeshInstance3D", true, false)[0]
	var mesh: Mesh = found.mesh
	root.free()
	return mesh
