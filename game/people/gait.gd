class_name Gait
extends RefCounted
## La marche d'un personnage, tirée du chemin qu'il fait vraiment à l'écran : le pas s'allonge
## et presse avec la vitesse, puis devient une course. Mêmes chiffres que
## `people_gait.gdshaderinc`, pour que le pied posé ne glisse pas.

## Hanche des modèles, en part de leur échelle.
const LEG: float = 1.305
const SOLDIER_LEG: float = 1.4645
## Marche, puis course : part du tour où le pied est posé, et portée du pied.
const PLANTED := Vector2(0.56, 0.2)
const REACH := Vector2(0.5, 0.46)
## Vitesses en jambes par seconde : le pas entier, le début de la course, la course.
const FULL_STEP: float = 1.5
const JOG: float = 2.0
const RUN: float = 5.5
## Des soldats marchent encore à grands pas à cette allure.
const SOLDIER_JOG: float = 6.0
const SOLDIER_RUN: float = 9.0
## Au plus deux tours par seconde : au-delà les jambes s'affolent.
const MOST_TURNS: float = 2.1
## Temps pour suivre un changement d'allure, en secondes.
const SETTLE: float = 0.1
## Au plus vite, ce que `walk` change en une seconde.
const EASE: float = 6.0
## Vitesse en dessous de laquelle il est à l'arrêt, en jambes par seconde.
const STILL: float = 0.04
## Au-delà, il a été déplacé d'un coup : il n'a pas marché.
const LEAP: float = 40.0

## De 0 à 1 il se met en marche, de 1 à 2 il court.
var walk: float = 0.0
## En radians, un tour pour deux pas.
var stride: float = 0.0

## Longueur de sa jambe, en unités de carte.
var _leg: float
var _jog: float = JOG
var _run: float = RUN
var _speed: float = 0.0


func _init(leg: float, start: float = 0.0) -> void:
	_leg = leg
	stride = start


static func of_soldiers() -> Gait:
	var gait := Gait.new(SOLDIER_LEG * ModelScale.SOLDIER)
	gait._jog = SOLDIER_JOG
	gait._run = SOLDIER_RUN
	return gait


## `distance` : le chemin fait pendant `delta`, en unités de carte.
## Rend de combien la foulée avance, en radians.
func advance(distance: float, delta: float) -> float:
	if delta <= 0.0:
		return 0.0
	var speed: float = distance / _leg / delta
	if speed > LEAP:
		return 0.0
	_speed = lerpf(_speed, speed, 1.0 - exp(-delta / SETTLE))
	if _speed < STILL and speed < STILL:
		walk = move_toward(walk, 0.0, EASE * delta)
		return 0.0
	var wanted: float = sqrt(minf(_speed / FULL_STEP, 1.0)) + smoothstep(_jog, _run, _speed)
	walk = move_toward(walk, wanted, EASE * delta)
	var pace: float = clampf(walk, 0.05, 1.0)
	var run: float = maxf(walk - 1.0, 0.0)
	var turn: float = 2.0 * lerpf(REACH.x, REACH.y, run) * pace / lerpf(PLANTED.x, PLANTED.y, run)
	var step: float = minf(speed / turn, MOST_TURNS) * delta * TAU
	stride = fmod(stride + step, TAU)
	return step


func show_on(figure: GeometryInstance3D) -> void:
	figure.set_instance_shader_parameter(&"walk", walk)
	figure.set_instance_shader_parameter(&"stride", stride)
