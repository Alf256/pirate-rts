class_name FallingTree
extends MeshInstance3D
## Arbre qui bascule, reste un instant au sol, puis disparaît.

const FALL_TIME: float = 1.9
const REST_TIME: float = 1.4
const FADE_TIME: float = 0.7
const LYING: float = 1.45


## `place` est la position de l'arbre debout. `slope` : pente du sol là où il tombe, en radians.
func fall(tree: Mesh, material: Material, place: Transform3D, slope: float = 0.0) -> void:
	mesh = tree
	material_override = material
	transform = place
	# Chacun tombe de son côté, toujours le même.
	var axis: Vector3 = _axis(place.origin)
	var tween: Tween = create_tween()
	tween.tween_method(
		func(angle: float) -> void: basis = Basis(axis, angle) * place.basis,
		0.0, LYING - slope, FALL_TIME
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_interval(REST_TIME)
	tween.tween_property(self, ^"scale", Vector3.ONE * 0.01, FADE_TIME)
	tween.tween_callback(queue_free)


## Vers où tombe l'arbre qui pousse à cette place.
static func heading(place: Vector3) -> Vector3:
	return _axis(place).cross(Vector3.UP)


static func _axis(place: Vector3) -> Vector3:
	return Vector3.RIGHT.rotated(Vector3.UP, place.x + place.z)
