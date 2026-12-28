class_name DugGround
extends RefCounted
## Trous creusés dans le sol affiché : cratères de boulets et tranchées. Chacun suit un trait, d'un
## seul point pour un cratère : un creux, puis un bourrelet de terre.

class Dig:
	extends RefCounted
	var from: Vector2
	var to: Vector2
	var radius: float
	var depth: float


## Le bourrelet finit à cette distance, en rayons du trou.
const EDGE: float = 1.75
## Hauteur du bourrelet, en part de la profondeur.
const RIM: float = 0.38
## Un trou ne descend pas plus bas : le sol prendrait la couleur de l'eau.
const FLOOR: float = 0.85
## Le bord ondule de cette part du rayon.
const RAGGED: float = 0.13
const HIGH: float = 100.0
const CELL: float = LevelledGround.CELL

var _digs: Dictionary[int, Dig] = {}
var _near: Dictionary[Vector2i, Array] = {}


## Renvoie la place touchée, avec ce qu'un trou de même numéro occupait.
func add(id: int, from: Vector2, to: Vector2, radius: float, depth: float) -> Rect2:
	var dig := Dig.new()
	dig.from = from
	dig.to = to
	dig.radius = radius
	dig.depth = depth
	var area: Rect2 = _area_of(dig)
	if _digs.has(id):
		area = area.merge(remove(id))
	_digs[id] = dig
	for cell: Vector2i in _cells_of(_area_of(dig)):
		_near.get_or_add(cell, []).append(dig)
	return area


func remove(id: int) -> Rect2:
	var dig: Dig = _digs[id]
	_digs.erase(id)
	for cell: Vector2i in _cells_of(_area_of(dig)):
		_near[cell].erase(dig)
		if _near[cell].is_empty():
			_near.erase(cell)
	return _area_of(dig)


func has(id: int) -> bool:
	return _digs.has(id)


func touches(area: Rect2) -> bool:
	for cell: Vector2i in _cells_of(area):
		for dig: Dig in _near.get(cell, []):
			if _area_of(dig).intersects(area):
				return true
	return false


## Hauteur en ce point, dont le sol sans trou est à `height`.
func height_at(point: Vector2, height: float) -> float:
	var hollow: float = 0.0
	var mound: float = 0.0
	for dig: Dig in _near.get(_cell_of(point), []):
		var share: float = _share_of(dig, point)
		if share < 1.0:
			hollow = maxf(hollow, dig.depth * (1.0 - share * share) ** 1.5)
		mound = maxf(mound, dig.depth * RIM * smoothstep(0.62, 1.0, share) * smoothstep(EDGE, 1.0, share))
	if hollow == 0.0 and mound == 0.0:
		return height
	# Dans un trou voisin, le bourrelet s'efface.
	mound *= 1.0 - smoothstep(0.0, 0.25, hollow)
	return maxf(height - hollow, minf(height, FLOOR)) + mound


## De combien le sol monte ou descend en ce point, sans regarder la mer.
func rise_at(point: Vector2) -> float:
	return height_at(point, HIGH) - HIGH if _near.has(_cell_of(point)) else 0.0


## Terre retournée en ce point, de 0 à 1.
func bareness_at(point: Vector2) -> float:
	var bare: float = 0.0
	for dig: Dig in _near.get(_cell_of(point), []):
		bare = maxf(bare, smoothstep(EDGE, 0.85, _share_of(dig, point)))
	return bare


## Distance au trait, en rayons du trou au bord inégal.
static func _share_of(dig: Dig, point: Vector2) -> float:
	var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(point, dig.from, dig.to)
	var way: Vector2 = point - nearest
	var angle: float = way.angle()
	var phase: float = dig.from.x * 3.1 + dig.from.y * 1.7
	var ragged: float = sin(angle * 3.0 + phase) * 0.6 + sin(angle * 7.0 + phase * 2.0) * 0.4
	return way.length() / (dig.radius * (1.0 + RAGGED * ragged))


static func _area_of(dig: Dig) -> Rect2:
	return Rect2(dig.from, Vector2.ZERO).expand(dig.to).grow(dig.radius * EDGE * (1.0 + RAGGED))


static func _cells_of(area: Rect2) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var last: Vector2i = _cell_of(area.end)
	for row: int in range(_cell_of(area.position).y, last.y + 1):
		for column: int in range(_cell_of(area.position).x, last.x + 1):
			cells.append(Vector2i(column, row))
	return cells


static func _cell_of(point: Vector2) -> Vector2i:
	return Vector2i((point / CELL).floor())
