class_name Mascot
extends AnimalGroup
## Ara apprivoisé des pirates : posé en haut d'un mât ou d'une taverne, il fait parfois un
## tour en l'air et revient. Il suit le modèle qui le porte.

## Secondes entre deux tours, dont le tour lui-même.
const PERIOD: float = 38.0
const TOUR: float = 9.0
## Tour et hauteur du vol, en unités de carte.
const RADIUS: float = 5.0
const RISE: float = 1.6

## Décalage entre deux mascottes.
var _phase: float = 0.0
var _model_scale: float = 1.0


## `place` : perchoir, dans les unités de `model`, affiché à l'échelle `model_scale`.
static func perch_on(model: Node3D, place: Vector3, model_scale: float, color: int) -> Mascot:
	var mascot := Mascot.new()
	mascot._model_scale = model_scale
	mascot._phase = fposmod(place.x * 7.0 + color * 13.0, PERIOD)
	mascot.position = place
	mascot.gather(
		Parrots.MODELS[color % Parrots.MODELS.size()], 1,
		(RADIUS * 2.0 + RISE) / model_scale + 1.0, Parrots.MOTION
	)
	model.add_child(mascot)
	return mascot


func pose(_index: int, at: float) -> Transform3D:
	var spread: float = pace(0, at)
	var perched := Basis(Vector3.UP, 0.7 + 0.5 * sin(at * 0.23)) * Basis(
		Vector3.BACK, Parrots.PERCHED_PITCH
	)
	var shown: Basis = perched
	if spread > 0.0:
		shown = Basis(perched.get_rotation_quaternion().slerp(
			facing(Vector3.ZERO, _circle(at + 0.05) - _circle(at - 0.05)).basis.get_rotation_quaternion(),
			spread
		))
	var size: float = ModelScale.PARROT / _model_scale
	return Transform3D(
		shown * Basis.from_scale(Vector3.ONE * size),
		_circle(at) / _model_scale + Vector3.UP * Parrots.FEET * size
	)


func pace(_index: int, at: float) -> float:
	var tour: float = fposmod(at + _phase, PERIOD)
	return clampf(minf(tour, TOUR - tour) / Parrots.TAKE_OFF, 0.0, 1.0)


## Cercle qui part du perchoir et y revient.
func _circle(at: float) -> Vector3:
	var share: float = clampf(fposmod(at + _phase, PERIOD) / TOUR, 0.0, 1.0)
	var angle: float = share * TAU
	return Vector3(
		(1.0 - cos(angle)) * RADIUS, sin(share * PI) * RISE, sin(angle) * RADIUS
	)
