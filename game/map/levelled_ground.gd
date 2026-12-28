class_name LevelledGround
extends RefCounted
## Terrain aplani en douceur sous chaque bâtiment, pour l'affichage seulement : les règles
## gardent le relief d'origine.

## Le sol est plat jusque-là autour d'un bâtiment : c'est `Balance.building_radius`. Le Fort,
## plus large, demande plusieurs sols (`PortPlan.citadel_ground`).
const FLAT: float = 3.4
## Puis il rejoint le relief à cette distance.
const REACH: float = 6.5
## Si près de son centre, un bâtiment impose sa hauteur à celle de ses voisins.
const CORE: float = 2.6
## La plage garde sa pente jusqu'à cette hauteur.
const BEACH: float = 0.5
## Côté des carrés où sont rangés les bâtiments.
const CELL: float = 8.0
## Un trou ne descend pas plus bas : le sol prendrait la couleur de l'eau.
const LOWEST: float = 0.85

## Terre remuée par les boulets, en plus de ce sol.
var shaped := ShapedGround.new()
## Hauteur de chaque sol aplani, par centre.
var _levels: Dictionary[Vector2, float] = {}
## Les sols aplanis à portée de chaque carré : x et y, puis la hauteur.
var _near: Dictionary[Vector2i, PackedVector3Array] = {}


func add(center: Vector2, height: float) -> void:
	_levels[center] = height
	for cell: Vector2i in _cells_around(center):
		var near: PackedVector3Array = _near.get(cell, PackedVector3Array())
		near.append(Vector3(center.x, center.y, height))
		_near[cell] = near


func remove(center: Vector2) -> void:
	_levels.erase(center)
	for cell: Vector2i in _cells_around(center):
		var others: PackedVector3Array = []
		for pad: Vector3 in _near[cell]:
			if Vector2(pad.x, pad.y) != center:
				others.append(pad)
		if others.is_empty():
			_near.erase(cell)
		else:
			_near[cell] = others


func has(center: Vector2) -> bool:
	return _levels.has(center)


## Vrai si un sol aplani change ce carré.
func touches(area: Rect2) -> bool:
	for pad: Vector3 in _near.get(_cell_of(area.get_center()), PackedVector3Array()):
		var center := Vector2(pad.x, pad.y)
		if center.distance_to(center.clamp(area.position, area.end)) < REACH:
			return true
	return false


## Hauteur affichée en ce point, dont le relief est à `natural`.
func height_at(point: Vector2, natural: float) -> float:
	return with_shape(point, levelled_at(point, natural))


## Hauteur en ce point, dont le sol sans terre remuée est à `height`.
func with_shape(point: Vector2, height: float) -> float:
	var rise: float = shaped.rise_at(point)
	return height + (rise if rise >= 0.0 else maxf(rise, minf(LOWEST - height, 0.0)))


## La même, sans les trous.
func levelled_at(point: Vector2, natural: float) -> float:
	var near: PackedVector3Array = _near.get(_cell_of(point), PackedVector3Array())
	var share: float = 0.0
	var total: float = 0.0
	var level: float = 0.0
	for pad: Vector3 in near:
		var distance: float = Vector2(pad.x, pad.y).distance_to(point)
		if distance >= REACH:
			continue
		var weight: float = smoothstep(REACH, FLAT, distance)
		share = maxf(share, weight)
		weight /= 0.01 + maxf(distance - CORE, 0.0) ** 2.0
		total += weight
		level += weight * pad.z
	if total == 0.0:
		return natural
	return lerpf(natural, level / total, share * smoothstep(0.0, BEACH, natural))


## Un carré regardé peut déborder d'un pas du relief.
static func _cells_around(center: Vector2) -> Array[Vector2i]:
	var reach := Vector2.ONE * (REACH + Relief.STEP)
	var first: Vector2i = _cell_of(center - reach)
	var last: Vector2i = _cell_of(center + reach)
	var cells: Array[Vector2i] = []
	for row: int in range(first.y, last.y + 1):
		for column: int in range(first.x, last.x + 1):
			cells.append(Vector2i(column, row))
	return cells


static func _cell_of(point: Vector2) -> Vector2i:
	return Vector2i((point / CELL).floor())
