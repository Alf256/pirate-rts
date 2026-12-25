class_name WakeTrailDisplay
extends MultiMeshInstance3D
## Traces laissées par les navires, à remonter pour retrouver une proie. L'hôte
## n'envoie que les morceaux que le joueur voit.

## Au-dessus des vagues, sous l'écume qui suit chaque navire.
const HEIGHT: float = 0.1
## Les morceaux se recouvrent un peu pour former une seule traînée.
const OVERLAP: float = 1.5
const ROOM: int = 256

var _balance := Balance.new()


func show_view(view: PlayerView) -> void:
	var trails: Array[WakeTrail] = view.wake_trails
	if trails.size() > multimesh.instance_count:
		multimesh.instance_count = ceili(float(trails.size()) / ROOM) * ROOM
	for index: int in trails.size():
		var place: Transform3D = placed(trails[index])
		multimesh.set_instance_transform(index, place)
		multimesh.set_instance_custom_data(index, Color(
			trails[index].freshness, place.basis.x.length(), place.basis.z.length()
		))
	multimesh.visible_instance_count = trails.size()


## L'avant du morceau est vers +X.
func placed(trail: WakeTrail) -> Transform3D:
	var size := Vector3(
		_balance.wake_piece_length * OVERLAP, 1.0, _balance.wake_width(trail.is_wide)
	)
	# Sur la scène, tourner à droite sur la carte est une rotation négative.
	var turn := Basis(Vector3.UP, -trail.heading)
	return Transform3D(
		turn * Basis.from_scale(size), MapSpace.to_scene(trail.position) + Vector3.UP * HEIGHT
	)
