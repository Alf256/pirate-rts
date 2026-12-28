class_name Stroller
extends RefCounted
## Un personnage qui va où on lui dit : `Glide` adoucit ses départs, ses arrêts et ses virages,
## `Gait` tire son pas du chemin fait, et ses gestes commencent et finissent peu à peu.

## Gestes et charge, en part par seconde.
const EASE: float = 3.5
## Écart au-delà duquel il est déplacé d'un coup, en unités de carte.
const LEAP: float = 2.0
const PULL: float = 9.0
## À cette distance de la porte, il est chez lui.
const DOORSTEP: float = 0.08

var figure: MeshInstance3D
var gait: Gait

var _glide: Glide
var _work: float = 0.0
var _carry: float = 0.0
## Unités de carte par unité du repère où on le déplace.
var _unit: float
var _is_new: bool = true


func _init(shown: MeshInstance3D, unit: float = 1.0, start: float = randf() * TAU) -> void:
	figure = shown
	gait = Gait.new(Gait.LEG * ModelScale.TOWNSFOLK, start)
	_unit = unit


## La prochaine place est prise d'un coup, et le prochain geste déjà commencé.
func forget() -> void:
	_glide = null
	_is_new = true


## Il part de là où on le voit, dans la scène.
func start_here() -> void:
	_glide = Glide.new(figure.global_position, figure.global_rotation.y, PULL, LEAP / _unit)


## `place` et `heading` : dans le repère du parent, ou de la scène si `is_global`.
func go(place: Vector3, heading: float, delta: float, is_global: bool = false) -> void:
	if _glide == null:
		_glide = Glide.new(place, heading, PULL, LEAP / _unit)
	var before: Vector3 = _glide.place
	_glide.follow(place, heading, delta)
	if is_global:
		figure.global_position = _glide.place
		figure.global_rotation.y = _glide.yaw
	else:
		figure.position = _glide.place
		figure.rotation.y = _glide.yaw
	gait.advance(before.distance_to(_glide.place) * _unit, delta)
	gait.show_on(figure)


func act(work: float, carry: float, delta: float) -> void:
	var most: float = INF if _is_new else EASE * delta
	_is_new = false
	_work = move_toward(_work, work, most)
	_carry = move_toward(_carry, carry, most)
	figure.set_instance_shader_parameter(&"work", smoothstep(0.0, 1.0, _work))
	figure.set_instance_shader_parameter(&"carry", smoothstep(0.0, 1.0, _carry))


## Comme `act`, quand `work` est déjà un geste réglé sans à-coup.
func act_as(work: float, carry: float, delta: float) -> void:
	act(work, carry, delta)
	_work = work
	figure.set_instance_shader_parameter(&"work", work)


## Vrai s'il a fini d'arriver à cette place, ou si personne ne l'a vu en chemin.
func is_at(place: Vector3, margin: float = 0.02) -> bool:
	return _glide == null or _glide.place.distance_to(place) * _unit < margin


## Vrai s'il a passé sa porte. Il a un peu de retard sur `trip`, et finit d'abord ses pas.
func is_home(trip: HomeTrip) -> bool:
	return trip.is_inside() and is_at(trip.points[-1], DOORSTEP)
