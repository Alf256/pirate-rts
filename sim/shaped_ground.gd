class_name ShapedGround
extends RefCounted
## Terre remuée par ce qui s'est passé dans la partie, en plus du relief d'origine : ce qu'elle
## a gagné ou perdu en hauteur, sur une grille fine. Un boulet y creuse un peu et rejette la terre
## autour ; un autre au même endroit creuse plus. Une pente trop raide s'éboule. L'hôte garde
## tout ; chaque joueur, ce qu'il a vu.

## Écart entre deux points, et points d'un carré, la part qui s'envoie d'un coup.
const CELL: float = 1.0 / 3.0
const SIDE: int = 24
const PATCH: float = CELL * SIDE
## Pas de hauteur d'un carré envoyé, sur un octet.
const NOTCH: float = 0.0125
const LEVEL: int = 128
## Montée la plus raide qui tient, d'un point à l'autre.
const STEEPEST: float = 0.85 * CELL
const SLIDES: int = 3
## Part de la terre arrachée qui retombe autour ; le reste se disperse.
const FALLBACK: float = 0.8
## La terre retombe jusqu'à cette distance, en rayons du trou.
const SPRAY: float = 2.3
## Elle part surtout dans le sens du tir.
const FORWARD: float = 0.75

var _patches: Dictionary[Vector2i, PackedFloat32Array] = {}


## `way` : direction du boulet, ou zéro s'il tombe droit. Renvoie les carrés changés.
func strike(
	place: Vector2, way: Vector2, radius: float, depth: float, deepest: float
) -> Array[Vector2i]:
	# Plus le trou est profond, plus la terre est dure.
	var hardness: float = clampf(1.0 + rise_at(place) / deepest, 0.0, 1.0)
	return _carve(place, place, way * FORWARD, radius, depth * hardness)


## Des pelles creusent un peu plus la tranchée qui suit ce trait, et jettent la terre du côté de
## `way`. Renvoie les carrés changés.
func dig(
	from: Vector2, to: Vector2, way: Vector2, radius: float, depth: float, deepest: float
) -> Array[Vector2i]:
	# Chaque coup de pelle creuse autant que le précédent, jusqu'au fond.
	var left: float = deepest + rise_at((from + to) / 2.0)
	return _carve(from, to, way, radius, clampf(left, 0.0, depth))


## `way` : le côté où va la terre, et de combien, de 0 à 1.
func _carve(
	from: Vector2, to: Vector2, way: Vector2, radius: float, depth: float
) -> Array[Vector2i]:
	var window: Rect2i = _window(from, radius * SPRAY).merge(_window(to, radius * SPRAY))
	var heights: PackedFloat32Array = _read(window)
	# Une pelle jette la terre sur les côtés, pas aux bouts : deux tranchées peuvent s'y joindre.
	var side: Vector2 = (to - from).normalized().orthogonal()
	var loose: float = 0.0
	var weights: PackedFloat32Array = []
	var total: float = 0.0
	weights.resize(heights.size())
	for index: int in heights.size():
		var spot: Vector2i = window.position + Vector2i(index % window.size.x, index / window.size.x)
		var point: Vector2 = Vector2(spot) * CELL
		var gap: Vector2 = point - Geometry2D.get_closest_point_to_segment(point, from, to)
		var share: float = gap.length() / radius
		if share < 1.0:
			var removed: float = depth * (1.0 - share * share)
			heights[index] -= removed
			loose += removed
		var weight: float = smoothstep(0.6, 1.05, share) * smoothstep(SPRAY, 1.1, share)
		if weight > 0.0:
			weight *= 1.0 + gap.normalized().dot(way)
			weight *= 0.5 + _grain(spot)
			if side != Vector2.ZERO:
				weight *= pow(gap.normalized().dot(side), 4.0)
			weights[index] = weight
			total += weight
	if total > 0.0:
		for index: int in heights.size():
			heights[index] += loose * FALLBACK * weights[index] / total
	_slide(heights, window.size.x)
	return _write(window, heights)


## Rend le sol à son relief d'origine dans ce rayon. Renvoie les carrés changés.
func flatten(center: Vector2, radius: float) -> Array[Vector2i]:
	var window: Rect2i = _window(center, radius)
	if patches_in(Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)).is_empty():
		return []
	var heights: PackedFloat32Array = _read(window)
	var is_changed: bool = false
	for index: int in heights.size():
		var spot: Vector2i = window.position + Vector2i(index % window.size.x, index / window.size.x)
		if heights[index] != 0.0 and (Vector2(spot) * CELL).distance_to(center) <= radius:
			heights[index] = 0.0
			is_changed = true
	return _write(window, heights) if is_changed else ([] as Array[Vector2i])


## Ce que la terre remuée ajoute au relief en ce point, ou lui retire.
func rise_at(point: Vector2) -> float:
	var spot: Vector2 = point / CELL
	var corner := Vector2i(spot.floor())
	var share: Vector2 = spot - Vector2(corner)
	var patch: Vector2i = _patch_of(corner)
	var inside: Vector2i = corner - patch * SIDE
	if inside.x < SIDE - 1 and inside.y < SIDE - 1:
		# Presque toujours : les quatre points sont dans le même carré.
		if not _patches.has(patch):
			return 0.0
		var heights: PackedFloat32Array = _patches[patch]
		var first: int = inside.y * SIDE + inside.x
		return lerpf(
			lerpf(heights[first], heights[first + 1], share.x),
			lerpf(heights[first + SIDE], heights[first + SIDE + 1], share.x), share.y
		)
	return lerpf(
		lerpf(_height(corner), _height(corner + Vector2i.RIGHT), share.x),
		lerpf(_height(corner + Vector2i.DOWN), _height(corner + Vector2i.ONE), share.x), share.y
	)


## Carrés remués qui touchent cette place.
func patches_in(area: Rect2) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	if _patches.is_empty():
		return found
	# Entre deux carrés, la pente appartient aux deux.
	var first := Vector2i((area.position / PATCH).floor())
	var last := Vector2i(((area.end + Vector2.ONE * CELL) / PATCH).floor())
	for row: int in range(first.y, last.y + 1):
		for column: int in range(first.x, last.x + 1):
			if _patches.has(Vector2i(column, row)):
				found.append(Vector2i(column, row))
	return found


func size() -> int:
	return _patches.size()


static func patch_at(point: Vector2) -> Vector2i:
	return Vector2i((point / PATCH).floor())


## Place d'un carré sur la carte, avec la pente qui le relie aux précédents.
static func area_of(patch: Vector2i) -> Rect2:
	return Rect2(Vector2(patch) * PATCH, Vector2.ONE * PATCH).grow_individual(CELL, CELL, 0.0, 0.0)


func packed(patch: Vector2i) -> PackedByteArray:
	var data: PackedByteArray = []
	data.resize(SIDE * SIDE)
	data.fill(LEVEL)
	if _patches.has(patch):
		var heights: PackedFloat32Array = _patches[patch]
		for index: int in heights.size():
			data[index] = clampi(roundi(heights[index] / NOTCH) + LEVEL, 0, 255)
	return data


func unpack(patch: Vector2i, data: PackedByteArray) -> void:
	var heights: PackedFloat32Array = []
	heights.resize(SIDE * SIDE)
	for index: int in heights.size():
		heights[index] = (data[index] - LEVEL) * NOTCH
	_patches[patch] = heights


## La terre trop raide glisse vers le bas, de proche en proche.
static func _slide(heights: PackedFloat32Array, width: int) -> void:
	for turn: int in SLIDES:
		for index: int in heights.size():
			for step: int in [1, width]:
				var other: int = index + step
				if other >= heights.size() or (step == 1 and other % width == 0):
					continue
				var excess: float = absf(heights[index] - heights[other]) - STEEPEST
				if excess > 0.0:
					var moved: float = excess * 0.4 * signf(heights[index] - heights[other])
					heights[index] -= moved
					heights[other] += moved


static func _window(center: Vector2, reach: float) -> Rect2i:
	var first := Vector2i(((center - Vector2.ONE * reach) / CELL).floor())
	return Rect2i(first, Vector2i(((center + Vector2.ONE * reach) / CELL).ceil()) - first + Vector2i.ONE)


func _read(window: Rect2i) -> PackedFloat32Array:
	var heights: PackedFloat32Array = []
	heights.resize(window.get_area())
	for index: int in heights.size():
		heights[index] = _height(
			window.position + Vector2i(index % window.size.x, index / window.size.x)
		)
	return heights


func _write(window: Rect2i, heights: PackedFloat32Array) -> Array[Vector2i]:
	var changed: Array[Vector2i] = []
	for index: int in heights.size():
		var spot: Vector2i = window.position + Vector2i(index % window.size.x, index / window.size.x)
		var patch: Vector2i = _patch_of(spot)
		if patch not in changed:
			if not _patches.has(patch):
				if absf(heights[index]) < NOTCH / 2.0:
					continue
				var blank: PackedFloat32Array = []
				blank.resize(SIDE * SIDE)
				_patches[patch] = blank
			changed.append(patch)
		var inside: Vector2i = spot - patch * SIDE
		_patches[patch][inside.y * SIDE + inside.x] = heights[index]
	return changed


func _height(spot: Vector2i) -> float:
	var patch: Vector2i = _patch_of(spot)
	if not _patches.has(patch):
		return 0.0
	var inside: Vector2i = spot - patch * SIDE
	return _patches[patch][inside.y * SIDE + inside.x]


static func _patch_of(spot: Vector2i) -> Vector2i:
	return Vector2i(floori(float(spot.x) / SIDE), floori(float(spot.y) / SIDE))


## De 0 à 1, toujours le même au même endroit : la terre ne retombe pas partout pareil.
static func _grain(spot: Vector2i) -> float:
	return fposmod(sin(spot.x * 12.9898 + spot.y * 78.233) * 43758.5453, 1.0)
