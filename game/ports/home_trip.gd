class_name HomeTrip
extends RefCounted
## Le trajet d'un habitant ou d'un ouvrier vers sa porte, la nuit, puis son retour à l'aurore.

const TURN_SPEED: float = 7.0

var points: Array[Vector3] = []
var length: float = 0.0
## Il part un peu après les autres : distance qu'il laisse passer d'abord.
var lag: float = 0.0
## Chemin déjà fait, retard compris.
var _done: float = 0.0


static func along(way: Array[Vector3], late: float = 0.0) -> HomeTrip:
	var trip := HomeTrip.new()
	trip.points = way
	trip.lag = late
	for index: int in way.size() - 1:
		trip.length += way[index].distance_to(way[index + 1])
	return trip


## Avance vers la maison, ou en revient.
func advance(step: float, is_homeward: bool) -> void:
	_done = move_toward(_done, lag + length if is_homeward else 0.0, step)


## Déjà rentré, sans marcher.
func finish() -> void:
	_done = lag + length


func travelled() -> float:
	return clampf(_done - lag, 0.0, length)


func is_away() -> bool:
	return _done > lag


func is_inside() -> bool:
	return _done >= lag + length


func place() -> Vector3:
	return _at(travelled())


## Vers où il marche, sur le sol.
func heading(is_homeward: bool) -> Vector3:
	var here: float = travelled()
	var way: Vector3 = _at(minf(here + 0.05, length)) - _at(maxf(here - 0.05, 0.0))
	return way if is_homeward else -way


func _at(distance: float) -> Vector3:
	for index: int in points.size() - 1:
		var span: float = points[index].distance_to(points[index + 1])
		if distance <= span and span > 0.0:
			return points[index].lerp(points[index + 1], distance / span)
		distance -= span
	return points[-1]
