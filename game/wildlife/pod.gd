class_name Pod
extends AnimalGroup
## Baleine seule ou groupe de dauphins au large. Ils nagent en rond et ne
## percent la surface que par moments. Du décor, sans effet sur les règles.

const DOLPHIN: PackedScene = preload("res://assets/models/dolphin.glb")
const WHALE: PackedScene = preload("res://assets/models/whale.glb")
const DOLPHINS: int = 3
## Distance entre deux dauphins côte à côte, et leur retard l'un sur l'autre.
const SPACING: float = 3.2
const DELAY: float = 0.7

var _radius: float
var _speed: float
## Hauteur du dos : moyenne, puis amplitude et durée d'une remontée.
var _depth: float
var _rise: float
var _period: float


func dive_as_dolphins() -> void:
	_radius = 20.0
	_speed = 6.5
	_depth = -1.0
	_rise = 2.4
	_period = 3.4
	gather(DOLPHIN, DOLPHINS, 32.0, {&"rate": 9.0, &"tail": 0.12})


func dive_as_whale() -> void:
	_radius = 26.0
	_speed = 2.2
	_depth = -2.9
	_rise = 2.3
	_period = 19.0
	gather(WHALE, 1, 38.0, {&"rate": 1.4, &"tail": 0.1})


func pose(index: int, at: float) -> Transform3D:
	var time: float = at - index * DELAY
	var radius: float = _radius + index * SPACING
	var angle: float = time * _speed / _radius
	var beat: float = time * TAU / _period
	var climb: float = cos(beat) * _rise * TAU / _period
	return facing(
		Vector3(cos(angle) * radius, _depth + sin(beat) * _rise, sin(angle) * radius),
		Vector3(-sin(angle) * _speed, climb, cos(angle) * _speed)
	)
