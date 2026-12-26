class_name WhaleTrailDisplay
extends MultiMeshInstance3D
## Traces de baleine : une file de ronds lisses, et l'écume de chaque souffle. L'hôte
## n'envoie que les marques que le joueur voit.

const HEIGHT: float = 0.1
const ROOM: int = 64
## Diamètre d'un rond lisse.
const ROUNDS: Dictionary[int, float] = {
	WhaleBreed.HUMPBACK: 4.4, WhaleBreed.BLUE: 8.0, WhaleBreed.SPERM: 5.0,
}
## Longueur et largeur de l'écume d'un souffle : large, petite et ronde, ou étirée.
const BLOWS: Dictionary[int, Vector2] = {
	WhaleBreed.HUMPBACK: Vector2(9.0, 9.0),
	WhaleBreed.BLUE: Vector2(4.0, 4.0),
	WhaleBreed.SPERM: Vector2(7.0, 3.0),
}
## Le souffle du cachalot retombe devant lui, à gauche, là où il penche.
const LEAN_REACH: float = 3.5


func show_view(view: PlayerView) -> void:
	var trails: Array[WhaleTrail] = view.whale_trails
	if trails.size() > multimesh.instance_count:
		multimesh.instance_count = ceili(float(trails.size()) / ROOM) * ROOM
	for index: int in trails.size():
		var place: Transform3D = placed(trails[index])
		multimesh.set_instance_transform(index, place)
		multimesh.set_instance_custom_data(index, Color(
			trails[index].freshness, float(trails[index].is_blow),
			place.basis.x.length(), place.basis.z.length()
		))
	multimesh.visible_instance_count = trails.size()


## L'avant de la marque est vers +X.
func placed(trail: WhaleTrail) -> Transform3D:
	var size := Vector2.ONE * ROUNDS[trail.breed]
	var center: Vector3 = MapSpace.to_scene(trail.position) + Vector3.UP * HEIGHT
	var heading: float = trail.heading
	if trail.is_blow:
		size = BLOWS[trail.breed]
		var lean: Vector2 = WhaleLook.LEANS[trail.breed]
		if lean != Vector2.ZERO:
			center += MapSpace.to_scene(lean.rotated(trail.heading) * LEAN_REACH)
			heading += lean.angle()
	return Transform3D(
		Basis(Vector3.UP, MapSpace.to_yaw(heading)) * Basis.from_scale(Vector3(size.x, 1.0, size.y)),
		center
	)
