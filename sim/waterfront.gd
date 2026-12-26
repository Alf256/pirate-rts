class_name Waterfront
extends RefCounted
## Rivage d'un port : une ligne douce qui part de son quai et suit la côte des deux côtés.
## Le port s'agrandit le long de cette ligne, et prend ainsi la forme de sa côte.

## Longueur mesurée de chaque côté du port.
const REACH: int = 32
## Le quai du port est droit jusque-là, puis rejoint la côte à cette distance.
const STRAIGHT: float = 5.5
const JOINED: float = 14.0
## Où l'on cherche le bord de l'eau, du large vers les terres.
const FARTHEST_OUT: float = 10.0
const FARTHEST_IN: float = -12.0
## Un cap ou une crique plus petits que cela n'incurvent pas le quai.
const SMOOTHING: int = 4
## Le quai ne tourne pas plus court : écart à la ligne du port par unité longée.
const STEEPEST: float = 0.5

var _port: Vector2
var _sea: Vector2
## Points tous les 1 de distance, à droite puis à gauche pour qui regarde la mer.
var _sides: Dictionary[int, PackedVector2Array] = {}


static func create(map: SeaMap, port: Vector2) -> Waterfront:
	var shore := Waterfront.new()
	shore._port = port
	var sea: Vector2 = map.seaward(port)
	shore._sea = Vector2.RIGHT if sea.is_zero_approx() else sea.normalized()
	for side: int in [1, -1]:
		shore._sides[side] = shore._follow(map, side)
	return shore


## La même ligne, avancée de `out` vers la mer partout, ou reculée dans les terres.
func moved(out: float) -> Waterfront:
	var line := Waterfront.new()
	line._sea = _sea
	line._port = _port + _sea * out
	for side: int in _sides:
		var points: PackedVector2Array = [line._port]
		var distance: float = 0.0
		while points.size() <= REACH and distance < REACH:
			distance += 0.25
			_lengthen(points, at(side, distance, out))
		while points.size() <= REACH:
			points.append(points[-1] * 2.0 - points[-2])
		line._sides[side] = points
	return line


## Direction du large vue du port.
func sea() -> Vector2:
	return _sea


## Point du rivage à cette distance du port, puis avancé de `out` vers la mer.
func at(side: int, distance: float, out: float = 0.0) -> Vector2:
	var points: PackedVector2Array = _sides[side]
	var index: int = clampi(floori(distance), 0, points.size() - 2)
	return points[index].lerp(points[index + 1], distance - index) + (
		seaward_at(side, distance) * out
	)


## Direction du large à cette distance du port.
func seaward_at(side: int, distance: float) -> Vector2:
	var points: PackedVector2Array = _sides[side]
	var index: int = clampi(floori(distance), 0, points.size() - 2)
	var here: Vector2 = _normal(points, index, side)
	return here.lerp(_normal(points, index + 1, side), clampf(distance - index, 0.0, 1.0)).normalized()


static func _normal(points: PackedVector2Array, index: int, side: int) -> Vector2:
	var before: Vector2 = points[maxi(index - 1, 0)]
	var after: Vector2 = points[mini(index + 1, points.size() - 1)]
	return (after - before).normalized().rotated(-side * PI / 2.0)


func _follow(map: SeaMap, side: int) -> PackedVector2Array:
	var along: Vector2 = _sea.rotated(side * PI / 2.0)
	var edge: PackedFloat32Array = []
	for step: int in REACH + SMOOTHING + 1:
		edge.append(_edge_of(map, _port + along * step))
	var points: PackedVector2Array = [_port]
	var out: float = 0.0
	var step: int = 0
	while points.size() <= REACH:
		step += 1
		var sum: float = 0.0
		for near: int in range(-SMOOTHING, SMOOTHING + 1):
			sum += edge[clampi(step + near, 0, edge.size() - 1)]
		var wanted: float = sum / (SMOOTHING * 2 + 1) * smoothstep(STRAIGHT, JOINED, step)
		out = clampf(wanted, out - STEEPEST, out + STEEPEST)
		var next: Vector2 = _port + along * step + _sea * out
		_lengthen(points, next)
	return points


## Prolonge la ligne jusqu'à ce point : un point tous les 1, même quand elle s'écarte.
static func _lengthen(points: PackedVector2Array, next: Vector2) -> void:
	while points.size() <= REACH and points[-1].distance_to(next) >= 1.0:
		points.append(points[-1] + points[-1].direction_to(next))


## Du port vers la mer, où la terre s'arrête devant ce point.
func _edge_of(map: SeaMap, point: Vector2) -> float:
	if map.islands.is_empty():
		return 0.0
	var out: float = FARTHEST_OUT
	while out > FARTHEST_IN and map.height_at(point + _sea * out) < 0.0:
		out -= 0.5
	return out
