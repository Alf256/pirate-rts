class_name PortOutline
extends RefCounted
## Contour du sol d'un port agrandi : celui de chaque aile, puis celui de l'enceinte qu'un Fort
## bâtit autour d'elle. Tout est en mètres des maquettes, dans l'axe du port : x vers la mer, y à
## droite.

## Le quai du port s'arrête là de chaque côté, et au moins là vers les terres.
const PORT_HALF: float = PortWing.PORT_EDGE / PortWing.METRE
const PORT_BACK: float = -7.0
## La cour passe sous le bord du quai : la rue n'a ni trou ni marche.
const OVERLAP: float = 2.0
## Autour des bâtiments du deuxième rang.
const MARGIN: float = 0.3
## Le contour perd les pointes et les fentes plus étroites que le double.
const CLEANING: float = 0.5
## Bord le plus court du contour.
const SHORTEST: float = 0.3
## Le rivage est relevé à ce pas.
const STEP: float = 0.6
const FAR: float = 60.0
## Du bord du quai au pied intérieur d'un mur d'enceinte.
const GAP: float = 0.12
## Les creux du contour plus étroits que le double sont fermés par un mur droit.
const HOLLOW: float = 2.2
## Demi-côté du donjon où les murs s'arrêtent, bastions compris.
const KEEP: float = 5.3


## Le bord du sol, sans pointe ni marche.
static func outline_of(wing: PortWing) -> PackedVector2Array:
	var bands: Array[PackedVector2Array] = band(
		wing, wing.quay[0], PortWing.PORT_EDGE - 2.0, wing.end(), PortWing.QUAY_BACK, PortWing.FRONT
	)
	var limits: Array[PackedVector2Array] = _limits_of_court(wing)
	for band: PackedVector2Array in _court_of(wing):
		for limit: PackedVector2Array in limits:
			band = largest(Geometry2D.clip_polygons(band, limit))
		bands.append(band)
	var outline: PackedVector2Array = []
	for band: PackedVector2Array in bands:
		outline = largest(Geometry2D.merge_polygons(outline, band)) if outline else band
	for change: float in [CLEANING, -CLEANING, -CLEANING, CLEANING]:
		outline = largest(Geometry2D.offset_polygon(outline, change, Geometry2D.JOIN_MITER))
	return _simple(largest(Geometry2D.clip_polygons(outline, port_floor())))


## Le quai du port lui-même : l'aile s'y appuie sans le couvrir.
static func port_floor() -> PackedVector2Array:
	return box(Rect2(PORT_BACK, -PORT_HALF, PortWing.FRONT + 1.5 - PORT_BACK, PORT_HALF * 2.0))


## Point du sol à cette distance le long du rang de `piece`.
static func point_at(
	wing: PortWing, piece: StringName, distance: float, out: float
) -> Vector2:
	var shore: Waterfront = wing.line_of(wing.quay[0])
	return (
		wing.line_of(piece).at(wing.side, distance, out * PortWing.METRE) - shore.at(wing.side, 0.0)
	).rotated(-shore.sea().angle()) / PortWing.METRE


## Bande de sol entre deux distances du port et deux profondeurs, en petits morceaux qui se
## recouvrent.
static func band(
	wing: PortWing, piece: StringName, from: float, to: float, back: float, front: float
) -> Array[PackedVector2Array]:
	var count: int = ceili((to - from) / STEP)
	var merged: PackedVector2Array = []
	for index: int in count:
		var start: float = lerpf(from, to, maxf(index - 0.2, 0.0) / count)
		var stop: float = lerpf(from, to, (index + 1.0) / count)
		var part: PackedVector2Array = Geometry2D.convex_hull([
			point_at(wing, piece, start, back), point_at(wing, piece, start, front),
			point_at(wing, piece, stop, front), point_at(wing, piece, stop, back),
		])
		part.remove_at(part.size() - 1)
		merged = largest(Geometry2D.merge_polygons(merged, part)) if merged else part
	return [merged]


## La rue et le fond de chaque cour. Au-delà des bâtiments, la cour continue jusqu'au port et
## jusqu'au bout du quai : `_limits_of_court` la coupe là.
static func _court_of(wing: PortWing) -> Array[PackedVector2Array]:
	var front: float = PortWing.FRONT + OVERLAP
	var bands: Array[PackedVector2Array] = []
	var pieces: Dictionary = PortWing.PIECES[wing.building]
	var backs: Array[float] = []
	for piece: StringName in wing.yard:
		backs.append((pieces[piece] as Vector2).y)
	# La ruelle appartient à la cour la plus profonde.
	var middle: float = _edge_of(wing, 0, 1)
	var other: float = _edge_of(wing, 1, -1)
	var alley: float = other if backs[0] < backs[1] else middle
	var reach: float = 6.0
	bands.append_array(band(
		wing, wing.yard[0], _edge_of(wing, 0, -1) - reach, alley, backs[0], front
	))
	bands.append_array(band(
		wing, wing.yard[1], alley - 0.2, _edge_of(wing, 1, 1) + reach, backs[1], front
	))
	return bands


## Bord d'un tronçon du deuxième rang : -1 vers le port, 1 vers le bout.
static func _edge_of(wing: PortWing, index: int, which: int) -> float:
	var piece: StringName = wing.yard[index]
	return wing.middles[piece] + which * wing.length_of(piece) / 2.0


## La cour s'arrête dans le prolongement du flanc du port et du bout du quai, ou juste après son
## dernier bâtiment s'il les dépasse.
static func _limits_of_court(wing: PortWing) -> Array[PackedVector2Array]:
	var piece: StringName = wing.quay[0]
	var corner: Vector2 = point_at(wing, piece, wing.end(), PortWing.QUAY_BACK)
	var inland: Vector2 = point_at(wing, piece, wing.end(), PortWing.QUAY_BACK - 1.0) - corner
	return [
		_beyond(wing, Vector2(PORT_BACK, wing.side * PORT_HALF), Vector2.LEFT, 0, -1),
		_beyond(wing, corner, inland.normalized(), 1, 1),
	]


## Tout ce qui est de l'autre côté de cette ligne, vers le port (-1) ou vers le large (1).
static func _beyond(
	wing: PortWing, corner: Vector2, inland: Vector2, index: int, which: int
) -> PackedVector2Array:
	var away: Vector2 = Vector2(0.0, wing.side * which)
	away = (away - inland * away.dot(inland)).normalized()
	var piece: StringName = wing.yard[index]
	var edge: float = _edge_of(wing, index, which)
	var depth: float = (PortWing.PIECES[wing.building][piece] as Vector2).y
	var past: float = 0.0
	for out: float in [PortWing.FRONT, depth]:
		past = maxf(past, (point_at(wing, piece, edge, out) - corner).dot(away) + MARGIN)
	var from: Vector2 = corner + away * past
	var limit: PackedVector2Array = [
		from - inland * FAR, from + inland * FAR,
		from + (inland + away) * FAR, from + (away - inland) * FAR,
	]
	return turned(limit)


static func box(rect: Rect2) -> PackedVector2Array:
	return turned([
		rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
		Vector2(rect.position.x, rect.end.y),
	])


static func turned(polygon: PackedVector2Array) -> PackedVector2Array:
	if Geometry2D.is_polygon_clockwise(polygon):
		polygon.reverse()
	return polygon


static func area_of(polygon: PackedVector2Array) -> float:
	var area: float = 0.0
	for index: int in polygon.size():
		area += polygon[index - 1].cross(polygon[index]) / 2.0
	return absf(area)


static func largest(polygons: Array[PackedVector2Array]) -> PackedVector2Array:
	var largest: PackedVector2Array = []
	for polygon: PackedVector2Array in polygons:
		if area_of(polygon) > area_of(largest):
			largest = polygon
	return largest


## Sans les points qui ne changent pas la ligne, ni les bords plus courts que `SHORTEST`.
static func _simple(polygon: PackedVector2Array) -> PackedVector2Array:
	var index: int = 0
	while index < polygon.size() and polygon.size() > 4:
		var next: int = (index + 1) % polygon.size()
		var useless: int = -1
		if _bump(polygon, index) < 0.02:
			useless = index
		elif polygon[index].distance_to(polygon[next]) < SHORTEST:
			useless = index if _bump(polygon, index) < _bump(polygon, next) else next
		if useless < 0:
			index += 1
			continue
		polygon.remove_at(useless)
		index = maxi(index - 2, 0)
	return polygon


## De combien ce point s'écarte de la ligne entre ses deux voisins.
static func _bump(polygon: PackedVector2Array, index: int) -> float:
	return polygon[index].distance_to(Geometry2D.get_closest_point_to_segment(
		polygon[index], polygon[index - 1], polygon[(index + 1) % polygon.size()]
	))


## Ce que l'enceinte entoure de ce côté du port, une fois l'aile bâtie. Le quai du port et le
## donjon ferment le contour : le mur ne passe pas entre eux. `keep` : le milieu du donjon.
static func enclosure_of(wing: PortWing, keep: Vector2) -> PackedVector2Array:
	var half: float = PORT_HALF + GAP
	var whole: PackedVector2Array = largest(Geometry2D.merge_polygons(outline_of(wing), box(Rect2(
		keep.x - KEEP, -half, PortWing.FRONT + 1.0 - keep.x + KEEP, half * 2.0
	))))
	for change: float in [HOLLOW, -HOLLOW, GAP]:
		whole = largest(Geometry2D.offset_polygon(whole, change, Geometry2D.JOIN_MITER))
	return whole


## De ce point à ce contour, 0 à l'intérieur. Le contour peut avoir des creux.
static func distance_to(outline: PackedVector2Array, point: Vector2) -> float:
	if Geometry2D.is_point_in_polygon(point, outline):
		return 0.0
	var least: float = INF
	for index: int in outline.size():
		least = minf(least, point.distance_to(
			Geometry2D.get_closest_point_to_segment(point, outline[index - 1], outline[index])
		))
	return least
