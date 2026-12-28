class_name Glide
extends RefCounted
## Suit une place et une direction qui changent par à-coups, sans jamais sauter : il accélère,
## ralentit et tourne peu à peu, et ne dépasse pas sa cible (ressort amorti, sans rebond).

## Écart au-delà duquel il est déplacé d'un coup.
const LEAP: float = 12.0
## Vitesses où il se met en marche, et où il s'arrête, en unités de carte par seconde.
const SETTING_OFF: float = 0.3
const STOPPING: float = 0.12

var place: Vector3
var yaw: float
var velocity := Vector3.ZERO

var is_moving: bool = false

var _spin: float = 0.0
## Raideur du ressort : il a du retard sur sa cible de 2 / `_pull` secondes.
var _pull: float
var _leap: float


func _init(start: Vector3, heading: float, pull: float, leap: float = LEAP) -> void:
	place = start
	yaw = heading
	_pull = pull
	_leap = leap


func jump(to: Vector3, heading: float) -> void:
	place = to
	yaw = heading
	velocity = Vector3.ZERO
	_spin = 0.0


func follow(target: Vector3, heading: float, delta: float) -> void:
	if place.distance_to(target) > _leap:
		jump(target, heading)
		return
	var fade: float = exp(-_pull * delta)
	var gap: Vector3 = place - target
	var push: Vector3 = velocity + gap * _pull
	place = target + (gap + push * delta) * fade
	velocity = (velocity - push * _pull * delta) * fade
	is_moving = velocity.length() > (STOPPING if is_moving else SETTING_OFF)
	var turn: float = angle_difference(heading, yaw)
	var twist: float = _spin + turn * _pull
	yaw = wrapf(heading + (turn + twist * delta) * fade, -PI, PI)
	_spin = (_spin - twist * _pull * delta) * fade
