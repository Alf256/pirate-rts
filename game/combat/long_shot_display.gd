class_name LongShotDisplay
extends Node3D
## Boulets des tirs longs en vol. Ils vont droit et à vitesse constante : leur
## place se calcule entre deux vues reçues.

const BALL_RADIUS: float = 0.32
const TRAIL_LENGTH: float = 4.0
const HEIGHT: float = 0.5
const ARC_HEIGHT: float = 2.0
## Distance sur laquelle les boulets montent, puis retombent.
const ARC_REACH: float = 15.0


class Flight:
	extends RefCounted
	var node: Node3D
	var shot: LongShot
	var time: float
	var flown: float = 0.0


var _flights: Dictionary[int, Flight] = {}
var _clock := ViewClock.new()
var _speed: float = Balance.new().long_shot_speed


func show_view(view: PlayerView) -> void:
	_clock.receive(view.time)
	for shot_id: int in _flights.keys():
		if not view.shots.has(shot_id):
			_flights[shot_id].node.queue_free()
			_flights.erase(shot_id)
	for shot: LongShot in view.shots.values():
		if not _flights.has(shot.id):
			var flight := Flight.new()
			flight.node = _create_balls(shot.direction)
			_flights[shot.id] = flight
		_flights[shot.id].shot = shot
		_flights[shot.id].time = view.time
	_place()


func _process(delta: float) -> void:
	_clock.advance(delta)
	for flight: Flight in _flights.values():
		flight.flown += _speed * delta
	_place()


func _place() -> void:
	for flight: Flight in _flights.values():
		var ahead: float = minf((_clock.now - flight.time) * _speed, flight.shot.remaining)
		var lift: float = minf(flight.flown, flight.shot.remaining - ahead) / ARC_REACH
		flight.node.position = (
			MapSpace.to_scene(flight.shot.position + flight.shot.direction * ahead)
			+ Vector3.UP * (HEIGHT + ARC_HEIGHT * clampf(lift, 0.0, 1.0))
		)


## Trois boulets et leur traînée, bien visibles : l'ennemi doit pouvoir esquiver.
func _create_balls(direction: Vector2) -> Node3D:
	var balls := Node3D.new()
	balls.rotation.y = MapSpace.to_yaw(direction.angle())
	add_child(balls)
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.08, 0.08, 0.1)
	var ball := SphereMesh.new()
	ball.radius = BALL_RADIUS
	ball.height = BALL_RADIUS * 2.0
	ball.radial_segments = 12
	ball.rings = 6
	ball.material = iron
	var smoke := StandardMaterial3D.new()
	smoke.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smoke.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke.albedo_color = Color(1.0, 0.95, 0.85, 0.35)
	var trail := BoxMesh.new()
	trail.size = Vector3(TRAIL_LENGTH, 0.12, 0.12)
	trail.material = smoke
	for index: int in 3:
		var side: float = (index - 1) * 1.1
		_add_mesh(balls, ball, Vector3(-absf(side) * 0.6, 0.0, side))
		_add_mesh(balls, trail, Vector3(-absf(side) * 0.6 - TRAIL_LENGTH / 2.0, 0.0, side))
	return balls


func _add_mesh(parent: Node3D, mesh: Mesh, place: Vector3) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = place
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
