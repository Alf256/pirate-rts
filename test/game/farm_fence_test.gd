extends GdUnitTestSuite
## Une clôture a beau être de travers, elle reste fermée et s'ouvre toujours au même endroit.

const STEP: float = 0.1
## Demi-largeur de l'ouverture, celle de `FENCE.gate` dans tools/models/farms.js.
const HALF_GATE: float = 1.4
## Où le regard cherche la planche du bas, en unités de carte.
const LOWEST: float = 0.04
const HIGHEST: float = 0.34


func test_the_fence_is_closed_but_for_its_opening() -> void:
	for scene: PackedScene in _fences():
		var solid: TriangleMesh = _solid_of(scene)
		for step: int in roundi(FarmGate.FENCE.x * 2.0 / STEP) - 1:
			var spot := Vector2((step + 1) * STEP - FarmGate.FENCE.x, FarmGate.FENCE.y)
			var gap: float = absf(spot.x - FarmGate.OPENING.x) - HALF_GATE
			# Un poteau a son épaisseur.
			if absf(gap) > 0.12:
				assert_bool(_is_closed(solid, spot, Vector2.DOWN)).override_failure_message(
					"%s, façade en %.1f" % [scene.resource_path, spot.x]
				).is_equal(gap > 0.0)


func test_the_other_sides_have_no_hole() -> void:
	# De chaque clôture, les deux côtés qui n'ont ni ouverture ni cour.
	var sides: Dictionary[int, Array] = {
		2: [Vector2.LEFT, Vector2.RIGHT], 1: [Vector2.UP, Vector2.RIGHT], 3: [Vector2.UP, Vector2.LEFT],
	}
	for side: int in DepositNode.FENCES:
		var solid: TriangleMesh = _solid_of(DepositNode.FENCES[side])
		for outward: Vector2 in sides[side]:
			var along: Vector2 = outward.orthogonal()
			var half: float = absf(along.dot(FarmGate.FENCE))
			for step: int in roundi(half * 2.0 / STEP) - 1:
				var spot: Vector2 = outward * absf(outward.dot(FarmGate.FENCE)) + along * (
					(step + 1) * STEP - half
				)
				assert_bool(_is_closed(solid, spot, outward)).override_failure_message(
					"Clôture %d, côté %s en %s" % [side, outward, spot]
				).is_true()


func _fences() -> Array[PackedScene]:
	var scenes: Array[PackedScene] = []
	scenes.assign(DepositNode.FENCES.values())
	return scenes


## Autour d'un domaine, la clôture fait le tour, s'ouvre à la route et s'arrête à l'eau.
func test_the_wide_fence_goes_round_but_for_the_road_and_the_water() -> void:
	var fence: FarmFence = auto_free(FarmFence.new())
	add_child(fence)
	var outline := PackedVector2Array([
		Vector2(-10, -10), Vector2(10, -10), Vector2(10, 10), Vector2(-10, 10)
	])
	var road := PackedVector2Array([Vector2(0, -20), Vector2(0, 0)])
	# La mer commence à droite.
	var ground: Callable = func(place: Vector2) -> float: return 1.0 if place.x < 7.0 else -1.0
	fence.show_around(outline, [road], ground)
	var solid: TriangleMesh = _solid_around(fence)
	for step: int in 38:
		var aside: float = step * 0.5 - 9.4
		assert_bool(_is_closed(solid, Vector2(-10.0, aside), Vector2.LEFT, 1.0)).is_true()
		if absf(aside) > FarmFence.HALF_GATE + 0.6 and aside < 6.0:
			assert_bool(_is_closed(solid, Vector2(aside, -10.0), Vector2.UP, 1.0)).is_true()
		elif absf(aside) < FarmFence.HALF_GATE - 0.6 or aside > 7.5:
			assert_bool(_is_closed(solid, Vector2(aside, -10.0), Vector2.UP, 1.0)).is_false()
	var panels: int = fence.get_child_count()
	fence.show_around(outline, [road], ground)
	assert_int(fence.get_child_count()).is_equal(panels)


func _solid_around(fence: Node3D) -> TriangleMesh:
	var faces := PackedVector3Array()
	for part: MeshInstance3D in fence.find_children("*", "MeshInstance3D", true, false):
		for corner: Vector3 in part.mesh.get_faces():
			faces.append(part.global_transform * corner)
	var solid := TriangleMesh.new()
	solid.create_from_faces(faces)
	return solid


## Vrai si une planche barre le passage vers `outward`.
func _is_closed(
	solid: TriangleMesh, spot: Vector2, outward: Vector2, ground: float = 0.0
) -> bool:
	var height: float = LOWEST
	while height <= HIGHEST:
		var from: Vector3 = MapSpace.to_scene(spot - outward * 0.3) + Vector3.UP * (ground + height)
		if not solid.intersect_segment(from, from + MapSpace.to_scene(outward * 0.6)).is_empty():
			return true
		height += 0.02
	return false


func _solid_of(scene: PackedScene) -> TriangleMesh:
	var model: Node3D = auto_free(scene.instantiate())
	var faces := PackedVector3Array()
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for corner: Vector3 in part.mesh.get_faces():
			faces.append(part.transform * corner * ModelScale.DEPOSIT)
	var solid := TriangleMesh.new()
	solid.create_from_faces(faces)
	return solid
