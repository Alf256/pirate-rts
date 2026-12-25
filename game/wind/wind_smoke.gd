class_name WindSmoke
extends CPUParticles3D
## Fumée que le vent emporte.

## Poussée du vent. Sans vent, la fumée garde la dérive de sa scène.
@export var push: float = 0.1

@onready var _calm: Vector3 = gravity


func _process(_delta: float) -> void:
	var way: Vector2 = StormWind.way_at(MapSpace.to_map(global_position))
	if way == Vector2.ZERO:
		return
	var drift := MapSpace.to_scene(way * push)
	if local_coords:
		drift = global_basis.orthonormalized().inverse() * drift
	gravity = Vector3(drift.x, _calm.y, drift.z)
