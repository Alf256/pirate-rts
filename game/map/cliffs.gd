class_name Cliffs
extends Node3D
## Paroi de roche des côtes à pic d'une île : une seule surface suit le rivage, plonge dans la mer
## et rejoint l'herbe du plateau. Elle a la matière du sol, donc rien ne marque leur rencontre.
## Purement visuel.

const MATERIAL: ShaderMaterial = preload("res://game/map/island.tres")
const FALLEN_ROCK: StringName = &"coast_rock"
## Hauteur du rivage suivi, et écart entre deux colonnes de la paroi.
const SHORE: float = 0.3
const COLUMN: float = 0.9
## Longueur d'un morceau de paroi, en colonnes. Hors de l'écran, il n'est pas dessiné.
const PIECE: int = 48
## Le plus court pan de rivage qui porte une paroi, en colonnes.
const SHORTEST: int = 8
## Bandes de la paroi, puis de son rebord.
const RISERS: int = 13
const CREST: int = 4
## Pied sous l'eau, avancée sur la mer, recul du haut de la paroi, et où le rebord rejoint le sol.
const DEEP: float = -2.2
const OVERHANG: float = 1.4
const LEAN: float = 1.7
const INLAND: float = 7.0
## Là où il n'y a pas de paroi, elle passe à cette profondeur sous le sol.
const BURIED: float = 1.1
## Paysage et hauteur du plateau d'où elle sort du sol, puis se dresse tout entière.
const SHEER := Vector2(0.2, 0.55)
const HEIGHTS := Vector2(2.6, 5.0)
## Colonnes sur lesquelles ces mesures sont adoucies, et rayon qui adoucit le rivage.
const FADE: int = 5
const CURVE: int = 3
## Relief de la roche : gros blocs, puis cassures.
const BLOCKS: float = 1.5
const CRACKS: float = 0.45
## Autour d'une route ou d'un bâtiment, la paroi s'enfonce sur cette distance.
const OPENING := Vector2(2.5, 7.0)
const FALLEN_ROCK_STEP: int = 5
const FALLEN_ROCK_SHARE: float = 0.6

static var _blocks: FastNoiseLite = _create_noise(FastNoiseLite.TYPE_CELLULAR, 11, 0.17)
static var _cracks: FastNoiseLite = _create_noise(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 23, 0.55)


## Un pan de rivage à pic, colonne par colonne.
class Run:
	extends RefCounted
	var feet: PackedVector2Array = []
	var inland: PackedVector2Array = []
	## De 0, sous le sol, à 1, dressée.
	var rise: PackedFloat32Array = []


var _relief: Relief
var _runs: Array[Run] = []
var _pieces: Array[MeshInstance3D] = []
## Pour chaque morceau : son pan de rivage et sa première colonne.
var _spans: Array[Vector2i] = []
## Sol que couvre chaque morceau, ses voisins compris.
var _areas: Array[Rect2] = []
## Morceaux à redessiner : une route en touche un plusieurs fois.
var _changed: Dictionary[int, bool] = {}


func _init(relief: Relief) -> void:
	_relief = relief
	for shore: PackedVector2Array in shores(relief):
		_runs.append_array(_runs_of(shore))
	for run: int in _runs.size():
		for first: int in range(0, _runs[run].feet.size() - 1, PIECE):
			var piece := MeshInstance3D.new()
			piece.material_override = MATERIAL
			# Dessinée avant l'île qu'elle cache.
			piece.sorting_offset = 40.0
			piece.mesh = _mesh_of(_runs[run], first)
			_pieces.append(piece)
			_spans.append(Vector2i(run, first))
			var area := Rect2(_runs[run].feet[first], Vector2.ZERO)
			for column: int in _columns_of(_runs[run], first - 1, PIECE + 2):
				area = area.expand(_runs[run].feet[column])
			_areas.append(area.grow(INLAND))
			add_child(piece)


## Une route ou un bâtiment prend cette place : la paroi s'y enfonce en douceur.
func open(center: Vector2, radius: float) -> void:
	for index: int in _pieces.size():
		if not _areas[index].grow(radius + OPENING.y).has_point(center):
			continue
		var run: Run = _runs[_spans[index].x]
		# Une colonne de plus de chaque côté sert aux bords du morceau.
		for column: int in _columns_of(run, _spans[index].y - 1, PIECE + 2):
			var gap: float = Geometry2D.get_closest_point_to_segment(
				center, run.feet[column], run.feet[column] + run.inland[column] * INLAND
			).distance_to(center) - radius
			if gap < OPENING.y:
				run.rise[column] = minf(run.rise[column], smoothstep(OPENING.x, OPENING.y, gap))
				_changed[index] = true
	if not _changed.is_empty():
		_redraw.call_deferred()


func _redraw() -> void:
	for index: int in _changed:
		_pieces[index].mesh = _mesh_of(_runs[_spans[index].x], _spans[index].y)
	_changed.clear()


## Blocs tombés au pied de la paroi.
func fallen_rocks() -> Array[Transform3D]:
	var rocks: Array[Transform3D] = []
	var random := RandomNumberGenerator.new()
	random.seed = hash(_relief.area().position)
	for run: Run in _runs:
		for column: int in range(0, run.feet.size(), FALLEN_ROCK_STEP):
			if random.randf() > FALLEN_ROCK_SHARE or run.rise[column] < 0.6:
				continue
			var place: Vector2 = run.feet[column] - run.inland[column] * random.randf_range(1.2, 2.6)
			rocks.append(Transform3D(
				Basis(Vector3.UP, random.randf() * TAU).scaled(
					Vector3.ONE * random.randf_range(0.9, 2.0)
				), Vector3(place.x, maxf(_relief.height_at(place), -0.6), place.y)
			))
	return rocks


## Le rivage de cette île, en lignes d'un point tous les `COLUMN`. Une ligne fermée finit par son
## premier point. La terre est à droite.
static func shores(relief: Relief) -> Array[PackedVector2Array]:
	var heights: PackedFloat32Array = relief.heights()
	var size: Vector2i = relief.grid_size()
	var origin: Vector2 = relief.area().position
	# Chaque carré que coupe le rivage donne un ou deux segments, d'un bord de carré à un autre.
	var links: Dictionary[Vector2i, Vector2i] = {}
	var points: Dictionary[Vector2i, Vector2] = {}
	for row: int in size.y - 1:
		for column: int in size.x - 1:
			var corner: int = row * size.x + column
			var is_dry: bool = heights[corner] > SHORE
			if (
				(heights[corner + 1] > SHORE) == is_dry and (heights[corner + size.x] > SHORE) == is_dry
				and (heights[corner + size.x + 1] > SHORE) == is_dry
			):
				continue
			var values: Array[float] = [
				heights[corner] - SHORE, heights[corner + 1] - SHORE,
				heights[corner + size.x + 1] - SHORE, heights[corner + size.x] - SHORE,
			]
			# Bords du carré : haut, droite, bas, gauche. Un bord a le même nom vu des deux côtés.
			var edges: Array[Vector2i] = [
				Vector2i(column * 2 + 1, row * 2), Vector2i(column * 2 + 2, row * 2 + 1),
				Vector2i(column * 2 + 1, row * 2 + 2), Vector2i(column * 2, row * 2 + 1),
			]
			var corners: Array[Vector2] = [
				Vector2(column, row), Vector2(column + 1, row), Vector2(column + 1, row + 1),
				Vector2(column, row + 1),
			]
			var exits: Array[int] = []
			var entries: Array[int] = []
			for index: int in 4:
				var after: int = (index + 1) % 4
				if (values[index] > 0.0) == (values[after] > 0.0):
					continue
				points[edges[index]] = origin + Relief.STEP * corners[index].lerp(
					corners[after], values[index] / (values[index] - values[after])
				)
				if values[index] > 0.0:
					entries.append(index)
				else:
					exits.append(index)
			for index: int in entries.size():
				links[edges[entries[index]]] = edges[exits[index]]
	var lines: Array[PackedVector2Array] = []
	while not links.is_empty():
		var first: Vector2i = links.keys()[0]
		var line: PackedVector2Array = [points[first]]
		var next: Vector2i = first
		while links.has(next):
			var from: Vector2i = next
			next = links[from]
			links.erase(from)
			line.append(points[next])
		lines.append(_evened(line))
	return lines


## La même ligne, un point tous les `COLUMN` environ.
static func _evened(line: PackedVector2Array) -> PackedVector2Array:
	var length: float = 0.0
	for index: int in range(1, line.size()):
		length += line[index - 1].distance_to(line[index])
	var count: int = maxi(roundi(length / COLUMN), 1)
	var evened: PackedVector2Array = [line[0]]
	var passed: float = 0.0
	for index: int in range(1, line.size()):
		var step: float = line[index - 1].distance_to(line[index])
		while evened.size() < count and passed + step >= length * evened.size() / count:
			evened.append(line[index - 1].lerp(
				line[index], (length * evened.size() / count - passed) / step
			))
		passed += step
	evened.append(line[-1])
	return evened


## Les pans à pic de ce rivage.
func _runs_of(shore: PackedVector2Array) -> Array[Run]:
	var is_closed: bool = shore[0].distance_to(shore[-1]) < 0.01
	var count: int = shore.size() - int(is_closed)
	if count < SHORTEST:
		return []
	var whole := Run.new()
	var raw: PackedFloat32Array = []
	for index: int in count:
		var foot := Vector2.ZERO
		for step: int in range(-CURVE, CURVE + 1):
			foot += shore[_step(index + step, count, is_closed)]
		whole.feet.append(foot / (CURVE * 2 + 1))
	for index: int in count:
		var way: Vector2 = (
			whole.feet[_step(index + CURVE, count, is_closed)]
			- whole.feet[_step(index - CURVE, count, is_closed)]
		).normalized()
		whole.inland.append(way.rotated(PI / 2.0))
		raw.append(
			smoothstep(SHEER.x, SHEER.y, Landscape.cliff(whole.feet[index]))
			* smoothstep(HEIGHTS.x, HEIGHTS.y, _relief.height_at(
				whole.feet[index] + whole.inland[index] * INLAND * 0.8
			))
		)
	for index: int in count:
		var sum: float = 0.0
		for step: int in range(-FADE, FADE + 1):
			sum += raw[_step(index + step, count, is_closed)]
		whole.rise.append(smoothstep(0.05, 0.9, sum / (FADE * 2 + 1)))
	return _cut(whole, is_closed)


static func _step(index: int, count: int, is_closed: bool) -> int:
	return posmod(index, count) if is_closed else clampi(index, 0, count - 1)


## Coupe le rivage là où aucune paroi ne sort du sol.
static func _cut(whole: Run, is_closed: bool) -> Array[Run]:
	var count: int = whole.feet.size()
	var start: int = whole.rise.find(0.0)
	var runs: Array[Run] = []
	var run: Run = null
	# Une île toute en falaises se referme sur sa première colonne.
	for step: int in count + int(is_closed):
		var index: int = (maxi(start, 0) + step) % count if is_closed else step
		var is_bare: bool = whole.rise[index] == 0.0
		if run == null and not is_bare:
			run = Run.new()
			if start >= 0 and step > 0:
				_copy(whole, (index - 1 + count) % count, run)
		if run != null:
			_copy(whole, index, run)
			if is_bare:
				runs.append(run)
				run = null
	if run != null:
		runs.append(run)
	return runs.filter(func(found: Run) -> bool: return found.feet.size() >= SHORTEST)


static func _copy(whole: Run, index: int, run: Run) -> void:
	run.feet.append(whole.feet[index])
	run.inland.append(whole.inland[index])
	run.rise.append(whole.rise[index])


static func _columns_of(run: Run, first: int, count: int) -> Array:
	return range(maxi(first, 0), mini(first + count, run.feet.size() - 1) + 1)


## Un morceau de paroi. Ses voisins donnent la pente de ses bords : la lumière n'a pas de couture.
func _mesh_of(run: Run, first: int) -> ArrayMesh:
	var columns: Array = _columns_of(run, first, PIECE)
	if columns.size() < 2:
		return null
	var rows: int = RISERS + CREST + 1
	var before: Array = _columns_of(run, first - 1, PIECE + 2)
	var points: PackedVector3Array = []
	for column: int in before:
		for row: int in rows:
			points.append(_point_at(run, column, row))
	var width: int = before.size()
	var normals: PackedVector3Array = []
	for column: int in width:
		for row: int in rows:
			var along: Vector3 = (
				points[mini(column + 1, width - 1) * rows + row] - points[maxi(column - 1, 0) * rows + row]
			)
			var rise: Vector3 = (
				points[column * rows + mini(row + 1, rows - 1)] - points[column * rows + maxi(row - 1, 0)]
			)
			normals.append(rise.cross(along).normalized())
	var indices: PackedInt32Array = []
	var skipped: int = (columns[0] as int) - (before[0] as int)
	for column: int in range(skipped, skipped + columns.size() - 1):
		if run.rise[(before[0] as int) + column] == 0.0 and run.rise[(before[0] as int) + column + 1] == 0.0:
			continue
		for row: int in rows - 1:
			var corner: int = column * rows + row
			for index: int in [0, rows, 1, 1, rows, rows + 1]:
				indices.append(corner + index)
	if indices.is_empty():
		return null
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Point de la paroi : `row` va du pied, sous l'eau, au bout du rebord, sous l'herbe.
func _point_at(run: Run, column: int, row: int) -> Vector3:
	var foot: Vector2 = run.feet[column]
	var inland: Vector2 = run.inland[column]
	var top: float = _relief.height_at(foot + inland * INLAND)
	var share: float = float(row) / (RISERS + CREST)
	var beneath: float = lerpf(-OVERHANG, INLAND, share)
	var ground: Vector2 = foot + inland * beneath
	var buried := Vector3(ground.x, _relief.height_at(ground) - BURIED, ground.y)
	var climb: float = minf(float(row) / RISERS, 1.0)
	var out: float = lerpf(-OVERHANG, LEAN, climb * climb)
	var height: float = lerpf(DEEP, top, climb)
	var rough: float = smoothstep(0.0, 0.15, climb)
	if row > RISERS:
		var crest: float = float(row - RISERS) / CREST
		out = lerpf(LEAN, INLAND, crest)
		var place: Vector2 = foot + inland * out
		height = maxf(lerpf(top, _relief.height_at(place), crest), _relief.height_at(place)) + (
			lerpf(0.25, -0.4, crest)
		)
		rough = 1.0 - crest
	var spot: Vector2 = foot + inland * out
	var rock := Vector3(spot.x, height, spot.y)
	var bump: float = _bump(rock) * rough
	rock += Vector3(-inland.x, 0.0, -inland.y) * bump
	if row >= RISERS:
		rock.y += bump * 0.35
	return buried.lerp(rock, run.rise[column])


## De combien la roche avance ici : des blocs séparés par des fentes, puis des cassures.
static func _bump(point: Vector3) -> float:
	var spot := Vector3(point.x, point.y * 0.75, point.z)
	return (_blocks.get_noise_3dv(spot) + 0.5) * -BLOCKS + _cracks.get_noise_3dv(spot) * CRACKS


static func _create_noise(type: FastNoiseLite.NoiseType, noise_seed: int, frequency: float) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.noise_type = type
	noise.seed = noise_seed
	noise.frequency = frequency
	noise.fractal_type = FastNoiseLite.FRACTAL_NONE
	noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	return noise
