class_name FarmPath
extends RefCounted
## Le chemin des ouvriers d'une exploitation jusqu'à la porte de sa maison, sans traverser une
## clôture, un mur ni un tas de foin. Les plans au sol viennent de `WaysHome`.

## Case des plans au sol, en unités de carte.
const CELL: float = 0.25
## Autour de l'exploitation et de sa maison.
const MARGIN: float = 9.0
## Une case occupée ou enfermée cède sa place à la plus proche d'où l'on passe, à tant de cases
## au plus.
const NUDGE: int = 5
## On s'arrête au plus à tant de cases de la porte : au portail d'un manoir, s'il est trop étroit.
const DOORSTEP: float = 13.0

var _grid := AStarGrid2D.new()
var _doors: Array[Vector2i] = []
## Pour chaque modèle posé, ses rangées et le passage de la grille à son plan.
var _plans: Array[Array] = []
var _placings: Array[Transform2D] = []
## Ce qu'on contourne sans en avoir le plan : x et y, puis le rayon.
var _blocks: Array[Vector3] = []
## Chemins déjà cherchés, par case de départ. Un ouvrier sans issue redemande le sien à chaque vue.
var _known: Dictionary[Vector2i, PackedVector2Array] = {}


## `pieces` : chaque modèle posé, et sa place sans son échelle. `spots` : l'exploitation et sa
## maison. `blocks` : ce qu'on contourne en rond, x et y, puis le rayon.
static func across(
	pieces: Dictionary[PackedScene, Transform3D], spots: Array[Vector2], blocks: Array[Vector3] = []
) -> FarmPath:
	var path := FarmPath.new()
	var area := Rect2(spots[0], Vector2.ZERO)
	for spot: Vector2 in spots:
		area = area.expand(spot)
	area = area.grow(MARGIN)
	path._grid.region = Rect2i((area.position / CELL).floor(), (area.size / CELL).ceil())
	path._grid.cell_size = Vector2.ONE * CELL
	path._grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	path._grid.update()
	for scene: PackedScene in pieces:
		path._add(scene.resource_path.get_file().get_basename(), pieces[scene])
	path._blocks = blocks
	for block: Vector3 in blocks:
		var middle := Vector2(block.x, block.y)
		var box := Rect2i(((middle - Vector2.ONE * block.z) / CELL).floor(), Vector2i.ONE * (
			ceili(block.z * 2.0 / CELL) + 1
		)).intersection(path._grid.region)
		for y: int in range(box.position.y, box.end.y):
			for x: int in range(box.position.x, box.end.x):
				if (Vector2(x, y) * CELL).distance_to(middle) < block.z:
					path._grid.set_point_solid(Vector2i(x, y))
	return path


## Points de la carte, de `from` à la porte la plus proche, ou rien.
func from(place: Vector2) -> PackedVector2Array:
	var start: Vector2i = _cell_of(place)
	if not _known.has(start):
		_known[start] = _search(place)
	return _known[start]


## D'un point à l'autre, ou tout droit s'il n'y a pas de chemin.
func between(start: Vector2, goal: Vector2) -> PackedVector2Array:
	var firsts: Array[Vector2i] = _free_near(_cell_of(start))
	var lasts: Array[Vector2i] = _free_near(_cell_of(goal))
	if firsts.is_empty() or lasts.is_empty():
		return [goal]
	var way: Array[Vector2i] = _grid.get_id_path(firsts[0], lasts[0])
	if way.is_empty():
		return [goal]
	return _straightened(way)


## Rien à cette distance.
func is_free(place: Vector2, room: float) -> bool:
	var reach: int = ceili(room / CELL)
	var cell: Vector2i = _cell_of(place)
	for y: int in range(-reach, reach + 1):
		for x: int in range(-reach, reach + 1):
			var other: Vector2i = cell + Vector2i(x, y)
			if not _grid.is_in_boundsv(other) or _grid.is_point_solid(other):
				return false
	return true


func _search(place: Vector2) -> PackedVector2Array:
	var best: Array[Vector2i] = []
	var shortest: float = INF
	for start: Vector2i in _free_near(_cell_of(place)):
		for door: Vector2i in _doors:
			# Au plus près de la porte, si un auvent la ferme.
			var steps: Array[Vector2i] = _free_near(door)
			if steps.is_empty():
				continue
			var way: Array[Vector2i] = _grid.get_id_path(start, steps[0], true)
			if way.is_empty() or Vector2(way[-1] - door).length() > DOORSTEP:
				continue
			var length: float = _length_of(way)
			if length < shortest:
				shortest = length
				best = way
		if not best.is_empty():
			break
	if best.is_empty():
		return []
	var points: PackedVector2Array = [place]
	if best[0] != _cell_of(place):
		# Il se dégage d'abord de son ouvrage.
		points.append(Vector2(best[0]) * CELL)
	points.append_array(_straightened(best))
	return points


## Les coins de ce chemin, sans son départ.
func _straightened(way: Array[Vector2i]) -> PackedVector2Array:
	var points: PackedVector2Array = []
	var index: int = 0
	while index < way.size() - 1:
		var next: int = way.size() - 1
		while next > index + 1 and not _is_straight(way[index], way[next]):
			next -= 1
		points.append(Vector2(way[next]) * CELL)
		index = next
	return points


func _add(plan: String, placed: Transform3D) -> void:
	var first: Vector2i = WaysHome.PLANS[plan][0]
	var rows: Array = WaysHome.PLANS[plan][1]
	for door: Vector2 in WaysHome.PLANS[plan][2]:
		_doors.append(_cell_of(MapSpace.to_map(placed * MapSpace.to_scene(door))))
	var into: Transform3D = placed.affine_inverse()
	# Dans le plan du modèle, un pas de colonne ou de rangée est toujours le même.
	var across: Vector2 = MapSpace.to_map(into.basis * Vector3.RIGHT)
	var down: Vector2 = MapSpace.to_map(into.basis * Vector3.BACK)
	var region: Rect2i = _grid.region
	var corner: Vector2 = (
		MapSpace.to_map(into * MapSpace.to_scene(Vector2(region.position) * CELL)) / CELL
		- Vector2(first) + Vector2.ONE * 0.5
	)
	_plans.append(rows)
	_placings.append(Transform2D(across, down, corner - across * region.position.x - down * region.position.y))
	for y: int in region.size.y:
		var spot: Vector2 = corner + down * y
		for x: int in region.size.x:
			if _is_marked(rows, spot):
				_grid.set_point_solid(region.position + Vector2i(x, y))
			spot += across


## Un pas en biais est plus long qu'un pas droit.
static func _length_of(way: Array[Vector2i]) -> float:
	var length: float = 0.0
	for index: int in range(1, way.size()):
		length += Vector2(way[index] - way[index - 1]).length()
	return length


static func _cell_of(place: Vector2) -> Vector2i:
	return Vector2i((place / CELL).round())


## De la plus proche à la plus lointaine.
func _free_near(cell: Vector2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for reach: int in NUDGE + 1:
		for y: int in range(-reach, reach + 1):
			for x: int in range(-reach, reach + 1):
				var other: Vector2i = cell + Vector2i(x, y)
				if maxi(absi(x), absi(y)) < reach or not _grid.is_in_boundsv(other):
					continue
				if not _grid.is_point_solid(other):
					found.append(other)
	return found


func _is_straight(one: Vector2i, other: Vector2i) -> bool:
	var steps: int = maxi(absi(other.x - one.x), absi(other.y - one.y)) * 4
	# Un peu de large de chaque côté : une ligne en biais ne frôle pas un coin.
	var aside: Vector2 = Vector2(other - one).normalized().orthogonal() * 0.75
	for step: int in range(1, steps):
		var spot: Vector2 = Vector2(one).lerp(Vector2(other), float(step) / steps)
		for block: Vector3 in _blocks:
			if (spot * CELL).distance_to(Vector2(block.x, block.y)) < block.z:
				return false
		for index: int in _plans.size():
			for beside: Vector2 in [spot, spot + aside, spot - aside]:
				if _is_marked(_plans[index], _placings[index] * beside):
					return false
	return true


static func _is_marked(rows: Array, spot: Vector2) -> bool:
	if spot.x < 0.0 or spot.y < 0.0 or spot.y >= rows.size():
		return false
	var line: String = rows[int(spot.y)]
	return int(spot.x) < line.length() and line[int(spot.x)] == "#"
