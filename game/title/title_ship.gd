class_name TitleShip
extends Node3D
## Navire du décor de lancement. Il fait le tour de l'île sans fin, sans rien d'autre
## d'une partie : ni nom, ni jauge, ni ordre.

var _radius: float
var _speed: float
## Place sur son cercle, en radians.
var _angle: float
var _swing: float = 0.0
var _model: Node3D
var _wake: Wake


## `speed` : en unités par seconde, négative pour tourner dans l'autre sens.
func set_course(faction: int, radius: float, speed: float, angle: float) -> void:
	_radius = radius
	_speed = speed
	_angle = angle
	_swing = angle * 7.0
	var look: ShipModels.Look = ShipModels.look_of(ShipType.of_faction(faction), faction)
	_model = ShipModels.create(look, faction)
	_model.scale = Vector3.ONE * ModelScale.SHIP
	add_child(_model)
	ShipCrew.board(_model, faction, ShipModels.CREW[look])
	_wake = preload("res://game/ships/wake.tscn").instantiate()
	_wake.transform = _wake.transform.scaled(Vector3.ONE * ModelScale.SHIP)
	add_child(_wake)
	_sail(0.0)
	# Toutes voiles dehors dès la première image.
	_wake.follow(absf(speed), speed / radius, 60.0)


## Direction du navire vue du milieu de l'île, en radians.
func angle() -> float:
	return _angle


func _process(delta: float) -> void:
	_sail(delta)
	_wake.follow(absf(_speed), _speed / _radius, delta)


func _sail(delta: float) -> void:
	_angle = wrapf(_angle + _speed / _radius * delta, 0.0, TAU)
	position = MapSpace.to_scene(Vector2.from_angle(_angle) * _radius)
	rotation.y = MapSpace.to_yaw(_angle + signf(_speed) * PI / 2.0)
	_swing += delta * ShipNode.BEAT
	_model.rotation = Vector3(
		sin(_swing * 0.8) * ShipNode.ROLL, 0.0, sin(_swing) * ShipNode.PITCH
	) * 1.4
	_model.position.y = sin(_swing + 0.9) * ShipNode.HEAVE * 1.4
