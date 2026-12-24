class_name Flock
extends AnimalGroup
## Mouettes qui tournent au-dessus d'une côte.

const MODEL: PackedScene = preload("res://assets/models/gull.glb")
const SIZE: int = 4
const SPEED: float = 6.0
const MIN_RADIUS: float = 8.0
const MAX_RADIUS: float = 17.0
const ALTITUDE: float = 15.0


func take_off() -> void:
	gather(MODEL, SIZE, MAX_RADIUS + ALTITUDE + 8.0, {&"rate": 6.0, &"flap": 0.28})


func pose(index: int, at: float) -> Transform3D:
	var share: float = float(index) / SIZE
	var radius: float = lerpf(MIN_RADIUS, MAX_RADIUS, share)
	var turn: float = -1.0 if index % 2 else 1.0
	var angle: float = turn * at * SPEED / radius + share * TAU
	var height: float = ALTITUDE + share * 5.0 + sin(at * 0.5 + index) * 1.5
	var flight: Transform3D = facing(
		Vector3(cos(angle) * radius, height, sin(angle) * radius),
		Vector3(-sin(angle), 0.0, cos(angle)) * turn
	)
	# Penchée vers l'intérieur du virage.
	return flight * Transform3D(Basis(Vector3.RIGHT, 0.35 * turn), Vector3.ZERO)
