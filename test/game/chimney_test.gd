extends GdUnitTestSuite
## Chaque fumée sort du haut d'un conduit : une cheminée qui dépasse son toit, ou un feu à ciel
## ouvert.

const FOLDER: String = "res://assets/models/"
## Bâtiments que le jeu montre finis. Les chantiers et les navires ne fument pas en ville.
const PREFIXES: Array[String] = [
	"port_", "building_", "farmhouse_", "farm_", "sawyer_", "bakery_", "upgrade_", "trade_",
]
## Ils fument par leur feu ou leur séchoir, sans conduit.
const OPEN_FIRES: Array[String] = ["lighthouse", "wreckers_light", "upgrade_fishing"]
## Écart permis entre la fumée et la bouche du conduit, en unités du modèle.
const GAP: float = 0.12
## Ce dont le conduit dépasse ce qui l'entoure à cette distance.
const RISE: float = 0.3
const REACH: float = 0.8


func test_smoke_comes_out_of_the_top_of_a_chimney() -> void:
	var count: int = 0
	for file: String in ResourceLoader.list_directory(FOLDER):
		if not file.ends_with(".glb") or not _is_checked(file):
			continue
		var model: Node3D = (load(FOLDER + file) as PackedScene).instantiate()
		var smokes: Array[Node] = model.find_children("smoke_*", "Node3D", true, false)
		if not smokes.is_empty():
			var meshes: Array[TriangleMesh] = []
			var places: Array[Transform3D] = []
			for part: Node in model.find_children("*", "MeshInstance3D", true, false):
				var mesh: TriangleMesh = (part as MeshInstance3D).mesh.generate_triangle_mesh()
				if mesh != null:
					meshes.append(mesh)
					places.append(TownLife.within(model, part as Node3D))
			for smoke: Node in smokes:
				count += 1
				var mouth: Vector3 = TownLife.within(model, smoke as Node3D).origin
				# Rien au-dessus, et le conduit juste en dessous.
				assert_float(_top(meshes, places, mouth)).override_failure_message(
					"%s : la fumée ne sort pas du haut d'un conduit" % file
				).is_between(mouth.y - GAP, mouth.y)
				for turn: int in 8:
					var side := Vector3.RIGHT.rotated(Vector3.UP, turn * PI / 4.0) * REACH
					assert_float(_top(meshes, places, mouth + side)).override_failure_message(
						"%s : la cheminée ne dépasse pas son toit" % file
					).is_less(mouth.y - RISE)
		model.free()
	assert_int(count).is_greater(40)


func _is_checked(file: String) -> bool:
	return (
		PREFIXES.any(func(prefix: String) -> bool: return file.begins_with(prefix))
		and not OPEN_FIRES.any(func(name: String) -> bool: return name in file)
	)


## Hauteur de ce qu'on voit d'en haut en ce point.
func _top(meshes: Array[TriangleMesh], places: Array[Transform3D], spot: Vector3) -> float:
	var top: float = -INF
	for index: int in meshes.size():
		var inside: Transform3D = places[index].affine_inverse()
		var hit: Dictionary = meshes[index].intersect_ray(
			inside * Vector3(spot.x, 50.0, spot.z), (inside.basis * Vector3.DOWN).normalized()
		)
		if not hit.is_empty():
			top = maxf(top, (places[index] * (hit.position as Vector3)).y)
	return top
