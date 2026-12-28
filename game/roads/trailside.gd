class_name Trailside
extends Node3D
## Bords d'un sentier de village : des cailloux et des touffes d'herbe, dessinés comme le reste du
## village. Ni bordure, ni borne, ni lanterne.

const PIECES: PackedScene = preload("res://assets/models/islander_trail.glb")
const TITLES: Array[String] = ["stone_a", "stone_b", "grass", "grass"]
const STEP: float = 1.7
## Part des places qui restent vides.
const BARE: float = 0.4
const SMALLEST: float = 0.45
const BIGGEST: float = 0.8


## `ground` donne la hauteur du sol. `walls` : le village et ses bâtiments, x et y puis le rayon.
func dress(network: RoadNetwork, ground: Callable, walls: PackedVector3Array) -> void:
	var random := RandomNumberGenerator.new()
	# Le même sentier garde les mêmes détails.
	random.seed = hash(network.squares)
	var places: Dictionary[String, Array] = {}
	for branch: PackedVector2Array in network.branches:
		var path: PackedVector2Array = RoadNetwork.spread(branch, STEP)
		for index: int in range(1, path.size()):
			var aside: Vector2 = (path[index] - path[index - 1]).normalized().orthogonal()
			for side: float in [1.0, -1.0]:
				var point: Vector2 = path[index] + aside * side * (
					RoadNetwork.HALF_WIDTH + random.randf_range(0.0, 0.35)
				)
				var title: String = TITLES[random.randi() % TITLES.size()]
				var turned := Basis(Vector3.UP, random.randf() * TAU).scaled(
					Vector3.ONE * random.randf_range(SMALLEST, BIGGEST)
				)
				if (
					random.randf() < BARE or network.edge_at(point) < 0.0
					or network.is_before_door(point) or _is_walled(point, walls)
				):
					continue
				if not places.has(title):
					places[title] = []
				places[title].append(Transform3D(turned, MapSpace.to_scene(point) + Vector3.UP * maxf(
					ground.call(point) as float, 0.0
				)))
	var models: Node3D = FactionModels.create(PIECES)
	for title: String in places:
		_scatter(models.find_child(title, true, false) as MeshInstance3D, places[title])
	models.free()


func _scatter(piece: MeshInstance3D, places: Array) -> void:
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = piece.mesh.duplicate()
	for surface: int in multimesh.mesh.get_surface_count():
		multimesh.mesh.surface_set_material(surface, piece.get_surface_override_material(surface))
	multimesh.instance_count = places.size()
	for index: int in places.size():
		multimesh.set_instance_transform(index, places[index])
	var pieces := MultiMeshInstance3D.new()
	pieces.name = String(piece.name)
	pieces.multimesh = multimesh
	add_child(pieces)


static func _is_walled(point: Vector2, walls: PackedVector3Array) -> bool:
	for wall: Vector3 in walls:
		if point.distance_to(Vector2(wall.x, wall.y)) < wall.z:
			return true
	return false
