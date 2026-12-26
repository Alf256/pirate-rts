class_name Relief
extends RefCounted
## Relief d'une île : plage ou falaise, plaine puis collines, selon la distance à
## la côte. Il décide où poussent les arbres et où l'on peut bâtir. Seul le
## contour compte pour la navigation.

## Au-delà de cette distance à la côte, la mer est au plus profond.
const SEA_REACH: float = 72.0

## Écart entre deux mesures de la distance à la côte.
const CELL_SIZE: float = 6.0
## Écart entre deux points du relief, deux fois plus fin.
const STEP: float = CELL_SIZE / 2.0
const SHORE_SLOPE: float = 0.22
const SHORE_WOBBLE: float = 9.0
const HILL_START: float = 16.0
const HILL_SLOPE: float = 0.5
## Hauteur des collines, puis hauteur ajoutée par les montagnes.
const MAX_HEIGHT: float = 24.0
const PEAK_HEIGHT: float = 88.0
## Une montagne commence à cette distance de la côte, des ports, des gisements et des
## plaines : les colons gardent du terrain facile.
const PEAK_INLAND: float = 14.0
const PEAK_FROM_PORT: float = 58.0
const PEAK_FROM_TERRACE: float = 24.0
## Raideur des versants.
const PEAK_SLOPE: float = 1.5
## Montée la plus raide qui laisse voir ce qui se trouve derrière, pour la caméra.
const SIGHT_SLOPE: float = 0.66
## Paroi derrière une carrière ou une mine : hauteur, début et
## fin depuis le gisement, demi-largeur.
const OUTCROP_HEIGHT: float = 46.0
const OUTCROP_START: float = 4.5
const OUTCROP_END: float = 62.0
const OUTCROP_WIDTH: float = 34.0
const AWAY_FROM_CAMERA: Vector2 = Vector2(-0.7071, -0.7071)
const SEABED: float = -4.0
## Côté d'un bloc de mesures, qui ne regarde que les bords de l'île les plus proches.
const BLOCK: int = 12
## Bosses de la taille d'un arbre, pour que rien ne paraisse lisse de près.
const BUMPS: float = 0.5
const CLIFF_HEIGHT: float = 10.0
const CLIFF_WIDTH: float = 5.0
## Le plateau d'une falaise redescend jusqu'à cette distance de la côte.
const CLIFF_END: float = 60.0
## Pas de falaise si près d'un port : il lui faut une grève.
const CLIFF_FREE: float = 55.0
## Sol aplani autour d'un gisement, d'un port ou d'une plaine, puis raccordé au relief.
const TERRACE_RADIUS: float = 13.0
const PORT_RADIUS: float = 16.0
const TERRACE_EDGE: float = 14.0
## Devant une paroi, le sol plat s'arrête là : la carrière est taillée dans la roche.
const TERRACE_BACK: float = 5.0
const MAX_TERRACE_HEIGHT: float = 12.0
var _ports: PackedVector2Array
var _shore_distances: PackedFloat32Array = []
var _origin: Vector2
var _columns: int
var _rows: int
var _heights: PackedFloat32Array = []


func _init(
	outline: PackedVector2Array, noise_seed: int, sea: Rect2,
	terraces: PackedVector2Array = [], plains: Array[Plain] = [],
	ports: PackedVector2Array = [], quarries: Array[Deposit] = []
) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = noise_seed
	noise.frequency = 0.02
	var box := Rect2(outline[0], Vector2.ZERO)
	for point: Vector2 in outline:
		box = box.expand(point)
	# Rien n'est visible hors de la mer représentée.
	box = box.grow(SEA_REACH).intersection(sea)
	# Même grille pour toutes les îles et pour la carte des côtes.
	_origin = sea.position + (
		((box.position - sea.position) / CELL_SIZE).floor() * CELL_SIZE
	)
	for port: Vector2 in ports:
		if box.has_point(port):
			_ports.append(port)
	var columns: int = ceili(box.size.x / CELL_SIZE) + 1
	var rows: int = ceili(box.size.y / CELL_SIZE) + 1
	_shore_distances.resize(columns * rows)
	for row: int in range(0, rows, BLOCK):
		for column: int in range(0, columns, BLOCK):
			_measure_block(
				Rect2i(column, row, BLOCK, BLOCK).intersection(Rect2i(0, 0, columns, rows)),
				columns, outline, noise
			)
	_columns = columns * 2 - 1
	_rows = rows * 2 - 1
	var distances: PackedFloat32Array = _refine(_shore_distances, columns, rows)
	_raise_ground(distances, noise)
	_raise_mountains(distances, noise_seed, terraces, plains, quarries)
	var rocks: Dictionary[Vector2, Vector2] = {}
	for quarry: Deposit in quarries:
		rocks[quarry.position] = quarry.rock
	for terrace: Vector2 in terraces:
		_level_ground(terrace, TERRACE_RADIUS, rocks.get(terrace, Vector2.ZERO))
	for plain: Plain in plains:
		_level_ground(plain.position, plain.radius)
	# Les ports en dernier : le terrain voisin ne remonte pas sur leurs extensions.
	for port: Vector2 in _ports:
		_level_ground(port, PORT_RADIUS)


## Mer représentée autour de cette carte, calée sur la grille.
static func sea_around(bounds: Rect2) -> Rect2:
	var area: Rect2 = bounds.grow(SEA_REACH)
	area.position = area.position.snapped(Vector2.ONE * CELL_SIZE)
	area.size = (area.size / CELL_SIZE).ceil() * CELL_SIZE
	return area


## Distance à la côte de chaque point mesuré, négative à l'intérieur des terres.
func shore_distances() -> Dictionary[Vector2, float]:
	var distances: Dictionary[Vector2, float] = {}
	@warning_ignore("integer_division")
	var columns: int = (_columns + 1) / 2
	for index: int in _shore_distances.size():
		@warning_ignore("integer_division")
		var cell := Vector2(index % columns, index / columns)
		distances[_origin + cell * CELL_SIZE] = _shore_distances[index]
	return distances


## Hauteur du sol, entre les points de la grille.
func height_at(point: Vector2) -> float:
	var cell: Vector2 = (point - _origin) / STEP
	var column: int = floori(cell.x)
	var row: int = floori(cell.y)
	if column < 0 or row < 0 or column >= _columns - 1 or row >= _rows - 1:
		return SEABED
	var weight: Vector2 = cell - Vector2(column, row)
	var corner: int = row * _columns + column
	return lerpf(
		lerpf(_heights[corner], _heights[corner + 1], weight.x),
		lerpf(_heights[corner + _columns], _heights[corner + _columns + 1], weight.x),
		weight.y
	)


## Pente du sol : 0 à plat, 1 à 45 degrés.
func slope_at(point: Vector2) -> float:
	var cell := Vector2i(((point - _origin) / STEP).floor())
	if not Rect2i(0, 0, _columns - 1, _rows - 1).has_point(cell):
		return 0.0
	var corner: int = cell.y * _columns + cell.x
	return Vector2(
		_heights[corner + 1] - _heights[corner],
		_heights[corner + _columns] - _heights[corner]
	).length() / STEP


## Direction de la descente, mesurée assez loin pour ignorer les bosses.
func downhill_at(point: Vector2) -> Vector2:
	var across := Vector2(CELL_SIZE, 0.0)
	var along := Vector2(0.0, CELL_SIZE)
	return Vector2(
		height_at(point - across) - height_at(point + across),
		height_at(point - along) - height_at(point + along)
	).normalized()


## Faux si ce carré est entièrement sous l'eau.
func has_land(tile: Rect2) -> bool:
	var first := Vector2i(((tile.position - _origin) / STEP).floor()).maxi(0)
	var last := Vector2i(((tile.end - _origin) / STEP).ceil()).min(Vector2i(_columns, _rows) - Vector2i.ONE)
	for row: int in range(first.y, last.y + 1, 2):
		for column: int in range(first.x, last.x + 1, 2):
			if _heights[row * _columns + column] > 0.0:
				return true
	return false


func area() -> Rect2:
	return Rect2(_origin, Vector2(_columns - 1, _rows - 1) * STEP)


## Points de la grille du relief, en colonnes et en rangées.
func grid_size() -> Vector2i:
	return Vector2i(_columns, _rows)


## Hauteurs de la grille, rangée par rangée.
func heights() -> PackedFloat32Array:
	return _heights


## Ajoute un point entre deux mesures, sur une courbe : la côte n'a plus d'angles.
static func _refine(
	values: PackedFloat32Array, columns: int, rows: int
) -> PackedFloat32Array:
	var wide: int = columns * 2 - 1
	var refined: PackedFloat32Array = []
	refined.resize(wide * (rows * 2 - 1))
	for row: int in rows:
		var from: int = row * columns
		var to: int = row * 2 * wide
		for column: int in columns:
			refined[to + column * 2] = values[from + column]
			if column < columns - 1:
				refined[to + column * 2 + 1] = _middle(
					values[from + maxi(column - 1, 0)], values[from + column],
					values[from + column + 1], values[from + mini(column + 2, columns - 1)]
				)
	for row: int in rows - 1:
		var line: int = row * 2 * wide
		var before: int = maxi(row - 1, 0) * 2 * wide
		var after: int = mini(row + 2, rows - 1) * 2 * wide
		for column: int in wide:
			refined[line + wide + column] = _middle(
				refined[before + column], refined[line + column],
				refined[line + 2 * wide + column], refined[after + column]
			)
	return refined


## Distance à la côte de chaque point du bloc.
func _measure_block(
	block: Rect2i, columns: int, outline: PackedVector2Array, noise: FastNoiseLite
) -> void:
	var center: Vector2 = _origin + (Vector2(block.position) + Vector2(block.size) / 2.0) * CELL_SIZE
	var reach: float = Vector2(block.size).length() * CELL_SIZE
	var edges: Array[Vector2] = []
	var nearest: float = _distance_to(center, outline)
	for index: int in outline.size():
		var from: Vector2 = outline[index]
		var to: Vector2 = outline[(index + 1) % outline.size()]
		if center.distance_to(
			Geometry2D.get_closest_point_to_segment(center, from, to)
		) <= nearest + reach:
			edges.append(from)
			edges.append(to)
	for row: int in range(block.position.y, block.end.y):
		for column: int in range(block.position.x, block.end.x):
			var point: Vector2 = _origin + Vector2(column, row) * CELL_SIZE
			var squared: float = INF
			for index: int in range(0, edges.size(), 2):
				squared = minf(squared, point.distance_squared_to(
					Geometry2D.get_closest_point_to_segment(point, edges[index], edges[index + 1])
				))
			# Positive en mer, négative sur terre.
			var distance: float = sqrt(squared) * (-1.0 if SeaMap.is_inside(point, outline) else 1.0)
			# Des criques et des pointes, sans s'écarter vraiment du contour.
			_shore_distances[row * columns + column] = distance + (
				noise.get_noise_2dv(point * 2.3) * SHORE_WOBBLE
			)


static func _middle(before: float, from: float, to: float, after: float) -> float:
	return (9.0 * (from + to) - before - after) / 16.0


func _raise_ground(distances: PackedFloat32Array, noise: FastNoiseLite) -> void:
	_heights.resize(distances.size())
	for row: int in _rows:
		for column: int in _columns:
			var index: int = row * _columns + column
			var distance: float = distances[index]
			if distance > CLIFF_WIDTH:
				_heights[index] = maxf(-distance * SHORE_SLOPE, SEABED)
				continue
			var point: Vector2 = _origin + Vector2(column, row) * STEP
			var height: float = _height_for(distance, noise.get_noise_2dv(point))
			if distance > -CLIFF_END:
				height += _cliff_at(point, distance)
			height += noise.get_noise_2dv(point * 7.0) * BUMPS * minf(-distance / 6.0, 1.0)
			_heights[index] = height


## Des crêtes et des vallées là où rien d'autre n'a besoin de place. Vues de la caméra,
## elles ne cachent ni la mer, ni un port, ni un gisement.
func _raise_mountains(
	distances: PackedFloat32Array, noise_seed: int, terraces: PackedVector2Array,
	plains: Array[Plain], quarries: Array[Deposit]
) -> void:
	var ridges := FastNoiseLite.new()
	ridges.seed = noise_seed + 100
	ridges.frequency = 0.0085
	ridges.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	ridges.fractal_octaves = 4
	# Les massifs laissent entre eux des vallées boisées.
	var massifs := FastNoiseLite.new()
	massifs.seed = noise_seed + 200
	massifs.frequency = 0.0042
	massifs.fractal_octaves = 2
	# Distance que chaque endroit occupé garde avec les montagnes.
	var kept_free: Dictionary[Vector2, float] = {}
	for plain: Plain in plains:
		kept_free[plain.position] = plain.radius + PEAK_FROM_TERRACE
	for terrace: Vector2 in terraces:
		kept_free[terrace] = TERRACE_RADIUS + PEAK_FROM_TERRACE
	for port: Vector2 in _ports:
		kept_free[port] = PEAK_FROM_PORT
	var outcrops: Dictionary[int, float] = _outcrops(quarries, terraces, plains)
	# Hauteur permise en chaque point de la rangée du dessus, en regardant depuis la
	# caméra, placée au sud-est.
	var sight: PackedFloat32Array = []
	sight.resize(_columns)
	sight.fill(0.0)
	for row: int in _rows:
		var next_sight: PackedFloat32Array = sight.duplicate()
		for column: int in _columns:
			var index: int = row * _columns + column
			var inland: float = -distances[index]
			if inland < 0.0 or column == 0:
				next_sight[column] = 0.0
				continue
			var allowed: float = sight[column - 1] + STEP * sqrt(2.0) * SIGHT_SLOPE
			var point: Vector2 = _origin + Vector2(column, row) * STEP
			var room: float = inland - PEAK_INLAND
			for place: Vector2 in kept_free:
				if room <= 0.0:
					break
				room = minf(room, point.distance_to(place) - kept_free[place])
			var outcrop: float = outcrops.get(index, 0.0)
			if room > 0.0 or outcrop > 0.0:
				var ridge: float = 0.62 + 0.62 * ridges.get_noise_2dv(point)
				var massif: float = smoothstep(-0.28, 0.12, massifs.get_noise_2dv(point))
				var rise: float = maxf(
					PEAK_HEIGHT * (1.0 - exp(-maxf(room, 0.0) * PEAK_SLOPE / PEAK_HEIGHT)) * massif,
					outcrop * minf(inland / PEAK_INLAND, 1.0)
				) * ridge
				# Un maximum adouci : une crête coupée net se verrait.
				var ground: float = _heights[index]
				var ceiling: float = maxf(allowed - ground, 0.0) + 2.0
				_heights[index] = ground + rise * ceiling / pow(
					pow(rise, 3.0) + pow(ceiling, 3.0), 1.0 / 3.0
				)
			for place: Vector2 in terraces:
				if point.distance_squared_to(place) < TERRACE_RADIUS * TERRACE_RADIUS:
					allowed = minf(allowed, _heights[index])
			next_sight[column] = allowed
		sight = next_sight
	# Les ports sont sur la côte : la mer juste derrière eux suffit à les montrer.


## Hauteur à ajouter derrière chaque carrière et chaque mine, par point du relief :
## elles se trouvent au pied d'une montagne.
func _outcrops(
	quarries: Array[Deposit], terraces: PackedVector2Array, plains: Array[Plain]
) -> Dictionary[int, float]:
	var found: Dictionary[int, float] = {}
	for deposit: Deposit in quarries:
		var quarry: Vector2 = deposit.position
		var first := Vector2i(((quarry - _origin - Vector2.ONE * OUTCROP_END) / STEP).floor())
		for row: int in range(maxi(first.y, 0), mini(first.y + ceili(OUTCROP_END * 2.0 / STEP), _rows)):
			for column: int in range(
				maxi(first.x, 0), mini(first.x + ceili(OUTCROP_END * 2.0 / STEP), _columns)
			):
				var point: Vector2 = _origin + Vector2(column, row) * STEP
				var along: float = (point - quarry).dot(deposit.rock)
				var across: float = absf((point - quarry).cross(deposit.rock))
				var rise: float = OUTCROP_HEIGHT * smoothstep(OUTCROP_START, OUTCROP_START + 6.0, along)
				rise *= smoothstep(OUTCROP_END, OUTCROP_END * 0.55, along)
				rise *= smoothstep(OUTCROP_WIDTH, OUTCROP_WIDTH * 0.45, across)
				for port: Vector2 in _ports:
					rise *= smoothstep(PORT_RADIUS, PORT_RADIUS + 20.0, point.distance_to(port))
				for terrace: Vector2 in terraces:
					if terrace != quarry:
						rise *= smoothstep(0.0, 14.0, point.distance_to(terrace) - TERRACE_RADIUS)
				for plain: Plain in plains:
					rise *= smoothstep(0.0, 14.0, point.distance_to(plain.position) - plain.radius)
					# La paroi ne cache pas la plaine qui est derrière elle.
					var ahead: float = (plain.position - point).dot(AWAY_FROM_CAMERA)
					var aside: float = absf((plain.position - point).cross(AWAY_FROM_CAMERA))
					if ahead > 0.0 and aside < plain.radius:
						rise = minf(rise, ahead * SIGHT_SLOPE * 0.5)
				if rise > 0.0:
					var index: int = row * _columns + column
					found[index] = maxf(found.get(index, 0.0), rise)
	return found


## Hauteur ajoutée à la plage par une falaise.
func _cliff_at(point: Vector2, distance: float) -> float:
	var cliff: float = Landscape.cliff(point)
	if cliff == 0.0:
		return 0.0
	for port: Vector2 in _ports:
		cliff *= smoothstep(CLIFF_FREE * 0.6, CLIFF_FREE, port.distance_to(point))
	var rise: float = smoothstep(0.5, -CLIFF_WIDTH, distance)
	# Le plateau redescend doucement vers l'intérieur.
	return cliff * CLIFF_HEIGHT * rise * smoothstep(-CLIFF_END, -12.0, distance)


## `rock` : direction de la paroi où ce terrain plat s'arrête, ou ZERO.
func _level_ground(center: Vector2, radius: float, rock: Vector2 = Vector2.ZERO) -> void:
	var level: float = clampf(height_at(center), 1.0, MAX_TERRACE_HEIGHT)
	var reach: float = radius + TERRACE_EDGE
	var first := Vector2i(((center - _origin - Vector2.ONE * reach) / STEP).floor())
	var last := Vector2i(((center - _origin + Vector2.ONE * reach) / STEP).ceil())
	for row: int in range(maxi(first.y, 0), mini(last.y, _rows - 1) + 1):
		for column: int in range(maxi(first.x, 0), mini(last.x, _columns - 1) + 1):
			var point: Vector2 = _origin + Vector2(column, row) * STEP
			var index: int = row * _columns + column
			# La plage garde sa pente jusqu'à l'eau.
			_heights[index] = lerpf(
				_heights[index], level,
				smoothstep(0.0, 0.9, _heights[index])
				* smoothstep(reach, radius, point.distance_to(center))
				* smoothstep(TERRACE_BACK + STEP, TERRACE_BACK, (point - center).dot(rock))
			)


static func _distance_to(point: Vector2, outline: PackedVector2Array) -> float:
	var nearest: float = INF
	for index: int in outline.size():
		nearest = minf(nearest, point.distance_to(Geometry2D.get_closest_point_to_segment(
			point, outline[index], outline[(index + 1) % outline.size()]
		)))
	return nearest


static func _height_for(distance: float, noise: float) -> float:
	if distance >= 0.0:
		return maxf(-distance * SHORE_SLOPE, SEABED)
	var inland: float = -distance
	var relief: float = 0.75 + noise
	var hills: float = maxf(inland - HILL_START, 0.0) * HILL_SLOPE * relief
	# Le sommet s'arrondit au lieu d'être coupé net.
	return inland * SHORE_SLOPE * (1.0 if inland < HILL_START else HILL_START / inland) + (
		MAX_HEIGHT * relief * (1.0 - exp(-hills / (MAX_HEIGHT * relief)))
	)
