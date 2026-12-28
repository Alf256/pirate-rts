class_name HenFlock
extends RefCounted
## Les poules d'une cour. Elles vont d'un coin à l'autre de leur terrain (`pen_hen`), convexe et
## dégagé, y picorent, et s'écartent des passants. C'est un décor, sans effet sur la partie.

class Hen:
	extends RefCounted
	var figure: Node3D
	var goal: Vector2
	## Secondes à picorer avant de repartir.
	var pause: float = 0.0
	## Chemin fait, en unités de carte : il rythme le pas.
	var walked: float = 0.0
	var is_scared: bool = false


## Unités de carte par seconde, au pas puis en fuite.
const PACE: float = 0.3
const FLIGHT: float = 1.0
## Un passant plus près la fait fuir, en unités de carte.
const FRIGHT: float = 0.5
const TURN_SPEED: float = 9.0
const PAUSE: Vector2 = Vector2(2.0, 6.0)
## Écart entre les places de deux poules, en unités de carte.
const ELBOW_ROOM: float = 0.35
const TRIES: int = 8
## Part de son terrain où elle va : son bec ne touche pas ce qui le borde.
const INSIDE: float = 0.9
## Radians du dandinement par unité de carte, et son ampleur.
const STRIDE: float = 42.0
const WADDLE: float = 0.13
const HEAD_BOB: float = 0.1
## Radians dont elle plonge pour picorer, et ses coups de bec par seconde.
const PECK: float = 0.75
const PECK_PACE: float = 1.5

## Coins du terrain, dans le repère du modèle.
var _pen: PackedVector2Array = []
## Échelle du modèle.
var _scale: float = 1.0
var _hens: Array[Hen] = []
var _random := RandomNumberGenerator.new()


func _init(model_scale: float) -> void:
	_scale = model_scale
	_random.seed = 7


func add_corner(place: Vector3) -> void:
	_pen.append(Vector2(place.x, place.z))


func add_hen(figure: Node3D) -> void:
	var hen := Hen.new()
	hen.figure = figure
	hen.goal = _place_of(figure)
	hen.pause = _random.randf_range(0.0, PAUSE.y)
	_hens.append(hen)


## `passers` : places de ceux qui marchent, dans le repère du modèle.
func move(delta: float, passers: Array[Vector2]) -> void:
	for hen: Hen in _hens:
		var place: Vector2 = _place_of(hen.figure)
		for passer: Vector2 in passers:
			if not hen.is_scared and place.distance_to(passer) * _scale < FRIGHT:
				hen.is_scared = true
				hen.pause = 0.0
				hen.goal = _refuge_from(passer, hen)
		if hen.pause > 0.0:
			_peck(hen, delta)
		else:
			_walk(hen, place, delta)


func _peck(hen: Hen, delta: float) -> void:
	hen.pause -= delta
	# Deux ou trois coups de bec, puis elle relève la tête.
	var bout: float = smoothstep(-0.1, 0.4, sin(hen.pause * 1.7))
	var dip: float = 0.5 + 0.5 * sin(hen.pause * PECK_PACE * TAU)
	hen.figure.rotation.x = 0.0
	hen.figure.rotation.z = -PECK * bout * dip
	if hen.pause <= 0.0:
		hen.goal = _free_place(hen)


func _walk(hen: Hen, place: Vector2, delta: float) -> void:
	var way: Vector2 = hen.goal - place
	var figure: Node3D = hen.figure
	if way.length() < 0.001:
		hen.is_scared = false
		hen.pause = _random.randf_range(PAUSE.x, PAUSE.y)
		return
	var yaw: float = atan2(-way.y, way.x)
	figure.rotation.y = lerp_angle(figure.rotation.y, yaw, minf(TURN_SPEED * delta, 1.0))
	# Elle se tourne avant d'avancer : ses pattes ne glissent pas de côté.
	var facing: float = maxf(cos(angle_difference(figure.rotation.y, yaw)), 0.0)
	var pace: float = (FLIGHT if hen.is_scared else PACE) / _scale
	var step: float = minf(pace * facing * facing * delta, way.length())
	place += way.normalized() * step
	figure.position.x = place.x
	figure.position.z = place.y
	hen.walked += step * _scale
	figure.rotation.x = sin(hen.walked * STRIDE) * WADDLE
	figure.rotation.z = -absf(sin(hen.walked * STRIDE)) * HEAD_BOB


## Un endroit du terrain où aucune autre ne va.
func _free_place(hen: Hen) -> Vector2:
	var place: Vector2 = _any_place()
	for attempt: int in TRIES:
		if _hens.all(func(other: Hen) -> bool:
			return other == hen or other.goal.distance_to(place) * _scale > ELBOW_ROOM):
			break
		place = _any_place()
	return place


## Le plus loin possible du passant, sans passer devant lui, sauf si elle est acculée.
func _refuge_from(passer: Vector2, hen: Hen) -> Vector2:
	var place: Vector2 = _place_of(hen.figure)
	var away: Vector2 = place - passer
	var best: Vector2 = place
	var farthest: Vector2 = place
	for attempt: int in TRIES:
		var other: Vector2 = _any_place()
		if away.dot(other - place) > 0.0 and other.distance_to(passer) > best.distance_to(passer):
			best = other
		if other.distance_to(passer) > farthest.distance_to(passer):
			farthest = other
	return best if best.distance_to(passer) * _scale > FRIGHT else farthest


## Au hasard dans le terrain : un triangle depuis le premier coin, puis un point dedans.
func _any_place() -> Vector2:
	var corner: int = _random.randi_range(1, _pen.size() - 2)
	var along: float = sqrt(_random.randf()) * INSIDE
	var side: Vector2 = _pen[corner].lerp(_pen[corner + 1], _random.randf())
	return _pen[0].lerp(side, along) + (_middle() - _pen[0]) * (1.0 - INSIDE)


func _middle() -> Vector2:
	var sum := Vector2.ZERO
	for corner: Vector2 in _pen:
		sum += corner
	return sum / _pen.size()


static func _place_of(figure: Node3D) -> Vector2:
	return Vector2(figure.position.x, figure.position.z)
