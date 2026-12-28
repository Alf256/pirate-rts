class_name BallFlight
extends MeshInstance3D
## Un boulet en vol vers la terre, pour qui voit d'où il part.

const ARC: float = 0.08
const HEIGHT: float = 0.8

var _from: Vector3
var _to: Vector3
var _time: float = 0.0
var _flight: float


static func create(from: Vector2, to: Vector3, flight: float) -> BallFlight:
	var ball := BallFlight.new()
	ball.mesh = BroadsideEffect.round_mesh()
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ball._from = Vector3(from.x, maxf(to.y, 0.0) + HEIGHT, from.y)
	ball._to = to
	ball._flight = flight
	ball.position = ball._from
	return ball


func _process(delta: float) -> void:
	_time += delta
	var share: float = _time / _flight
	if share >= 1.0:
		queue_free()
		return
	position = _from.lerp(_to, share)
	position.y += sin(share * PI) * _from.distance_to(_to) * ARC
