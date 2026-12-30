class_name Forest
extends RefCounted
## Arbres de la carte, semés selon le paysage : les mêmes chez tous les joueurs.
## Un arbre est désigné par son rang. Cette liste ne change jamais : chaque partie
## retient de son côté ceux qui sont abattus.

const NO_TREE: int = -1
## Côté d'un carré de terre semé d'un coup.
const TILE: float = 90.0
## Écart moyen entre deux arbres de la forêt vierge.
const SPACING: float = 2.8
## Taille des arbres, des plantes et des rochers par rapport à leur modèle.
const PLANT_SCALE: float = 1.55
## Laissé libre au départ : juste la place du port, puis du gisement. Le joueur
## abat le reste.
const PORT_CLEARING: float = 7.0
const QUAY_CLEARING: float = 6.0
const DEPOSIT_CLEARING: float = 7.5
const FIELD_CLEARING: float = 11.0
## Autour de la cour d'une exploitation.
const YARD_ROOM: float = 0.6
## Aucun arbre ne cache un champ ni la place d'un Fort à la caméra : demi-largeur et demi-profondeur du champ,
## hauteur d'un grand arbre, et distance où il ne gêne plus.
const FIELD_ROOM: float = 9.0
const TREE_HEIGHT: float = 10.0
const FIELD_SIGHT: float = 45.0
## D'un Fort, il suffit de voir les murs.
const FORT_WALLS: float = 3.0
const FIELDS: Array[int] = [Goods.FOOD, Goods.SPICES]
## Un troupeau tourne autour de son gisement.
const HERD_CLEARING: float = 13.0
## Une clairière est irrégulière : jusqu'à cette part de plus que son rayon.
const CLEARING_EDGE: float = 1.45
const LOWEST_GROUND: float = -0.6
## Rien ne pousse contre la paroi d'une falaise de cette raideur.
const SHEER: float = 0.5
const CLIFF_TOP: float = 6.5
## Côté d'une case où chercher les arbres proches d'un point.
const BUCKET: float = 18.0
## Distance entre deux points d'un trajet à pied, et eau que l'on passe à gué.
const PATH_STEP: float = 3.0
const FORD_DEPTH: float = -0.5

## Part des places occupées par chaque espèce ; le reste est vide.
const SHARES: Dictionary[int, Dictionary] = {
	Landscape.Kind.BEACH: {
		&"palm": 0.1, &"palm_leaning": 0.09, &"palm_cluster": 0.05, &"fan_palm": 0.03,
		&"bush": 0.04, &"coast_rock": 0.012, &"driftwood": 0.014,
	},
	Landscape.Kind.PALMS: {
		&"palm": 0.17, &"palm_leaning": 0.09, &"palm_cluster": 0.12, &"palm_royal": 0.13,
		&"fan_palm": 0.12, &"jungle_tree": 0.05, &"bush": 0.05, &"flower_bush": 0.02,
		&"mossy_rock": 0.008,
	},
	Landscape.Kind.JUNGLE: {
		&"jungle_tree": 0.24, &"fig": 0.16, &"island_tree": 0.13, &"kapok": 0.1,
		&"palm_royal": 0.12, &"palm": 0.05, &"palm_cluster": 0.05, &"mossy_rock": 0.018,
	},
	Landscape.Kind.MEADOW: {
		&"palm": 0.12, &"fan_palm": 0.12, &"palm_royal": 0.06, &"jungle_tree": 0.05,
		&"island_tree": 0.05, &"flower_bush": 0.05, &"bush": 0.07, &"rock": 0.008,
	},
	Landscape.Kind.SAVANNA: {
		&"acacia": 0.24, &"fan_palm": 0.08, &"dry_bush": 0.16, &"rock": 0.018, &"crag": 0.004,
	},
	Landscape.Kind.MANGROVE: {&"mangrove": 0.62},
	Landscape.Kind.CLIFF: {&"crag": 0.012, &"rock": 0.02, &"bush": 0.12},
}
## Celles qui donnent du bois. Les autres sont du décor.
const TREES: Array[StringName] = [
	&"palm", &"palm_leaning", &"palm_royal", &"palm_cluster", &"fan_palm", &"jungle_tree", &"fig", &"island_tree", &"kapok", &"mangrove",
	&"acacia",
]


class Grove:
	extends RefCounted
	## Carré de terre et ce qui y pousse.
	var area: Rect2
	var relief: Relief
	## Clairières qui le touchent.
	var clearings: Dictionary[Vector2, float] = {}
	## Champs et Forts qu'un de ses arbres pourrait cacher : (x, hauteur, y de la carte).
	var fields: PackedVector3Array = []
	## Rangs des arbres de chaque espèce.
	var trees: Dictionary[StringName, PackedInt32Array] = {}
	## Places des buissons et des rochers.
	var decor: Dictionary[StringName, Array] = {}


var groves: Array[Grove] = []
## Place, taille et orientation de chaque arbre.
var _places: Array[Transform3D] = []
var _positions: PackedVector2Array = []
var _reliefs: Array[Relief] = []
var _buckets: Dictionary[Vector2i, PackedInt32Array] = {}
## Arbres accessibles à pied depuis un point, déjà cherchés.
var _reachable: Dictionary[Vector3, PackedInt32Array] = {}


func _init(map: SeaMap) -> void:
	_reliefs = map.reliefs()
	var clearings: Dictionary[Vector2, float] = _clearings_of(map)
	var fields: PackedVector3Array = []
	for deposit: Deposit in map.deposits:
		if deposit.goods in FIELDS:
			fields.append(Vector3(
				deposit.position.x, map.height_at(deposit.position), deposit.position.y
			))
	for port: Vector2 in map.all_ports():
		var fort: Vector2 = map.port_plan(port).citadel()
		fields.append(Vector3(fort.x, map.height_at(fort) + FORT_WALLS, fort.y))
	for relief: Relief in _reliefs:
		for tile: Rect2 in tiles(relief):
			groves.append(_sow_grove(relief, tile, clearings, fields))
	for point: Vector2 in map.planted:
		_add_tree(Transform3D(Basis.IDENTITY, Vector3(point.x, 0.0, point.y)))


func size() -> int:
	return _positions.size()


func position_of(tree: int) -> Vector2:
	return _positions[tree]


## Vecteur (x, hauteur, y de la carte), et taille de l'arbre.
func place_of(tree: int) -> Transform3D:
	return _places[tree]


## Son espèce, ou "" s'il a été planté à part.
func species_of(tree: int) -> StringName:
	for grove: Grove in groves:
		for species: StringName in grove.trees:
			var ranks: PackedInt32Array = grove.trees[species]
			if tree >= ranks[0] and tree <= ranks[-1]:
				return species
	return &""


## Arbres à moins de `reach` d'un point.
func near(center: Vector2, reach: float) -> PackedInt32Array:
	var found: PackedInt32Array = []
	var first: Vector2i = _bucket_of(center - Vector2.ONE * reach)
	var last: Vector2i = _bucket_of(center + Vector2.ONE * reach)
	for column: int in range(first.x, last.x + 1):
		for row: int in range(first.y, last.y + 1):
			for tree: int in _buckets.get(Vector2i(column, row), PackedInt32Array()):
				if _positions[tree].distance_squared_to(center) <= reach * reach:
					found.append(tree)
	return found


## Arbres que l'on atteint à pied depuis ce port, en ligne droite.
func reachable(port: Vector2, reach: float) -> PackedInt32Array:
	var key := Vector3(port.x, port.y, reach)
	if not _reachable.has(key):
		_reachable[key] = within_walk(port, reach)
	return _reachable[key]


## La même chose sans rien retenir, pour une place qui bouge avec le pointeur.
func within_walk(center: Vector2, reach: float) -> PackedInt32Array:
	var relief: Relief = _relief_at(center)
	var found: PackedInt32Array = []
	for tree: int in near(center, reach):
		if relief == null or _is_dry(relief, center, _positions[tree]):
			found.append(tree)
	return found


## Carrés de terre d'une île.
static func tiles(relief: Relief) -> Array[Rect2]:
	var found: Array[Rect2] = []
	var area: Rect2 = relief.area()
	for column: int in ceili(area.size.x / TILE):
		for row: int in ceili(area.size.y / TILE):
			var tile := Rect2(
				area.position + Vector2(column, row) * TILE, Vector2.ONE * TILE
			).intersection(area)
			if relief.has_land(tile):
				found.append(tile)
	return found


## Place de chaque plante de ce carré : une par case de côté `spacing` au plus.
## `is_low` : l'herbe pousse aussi au pied des falaises, là où un arbre ne tient pas.
static func sow(
	grove: Grove,
	random: RandomNumberGenerator,
	shares: Dictionary[int, Dictionary],
	spacing: float,
	is_low: bool = false,
) -> Dictionary[StringName, Array]:
	var places: Dictionary[StringName, Array] = {}
	var most_crowded: float = 0.0
	for species: Dictionary in shares.values():
		most_crowded = maxf(most_crowded, species.values().reduce(
			func(sum: float, share: float) -> float: return sum + share
		))
	for column: int in floori(grove.area.size.x / spacing):
		for row: int in floori(grove.area.size.y / spacing):
			var draw: float = random.randf()
			if draw > most_crowded:
				continue
			# À un endroit au hasard de la case : ni rangées, ni paquets.
			var point: Vector2 = grove.area.position + spacing * Vector2(
				column + random.randf(), row + random.randf()
			)
			var height: float = grove.relief.height_at(point)
			if height < LOWEST_GROUND:
				continue
			var kind: Landscape.Kind = Landscape.kind_at(
				point, height, grove.relief.slope_at(point)
			)
			var model: StringName = _pick(shares[kind], draw)
			if model.is_empty() or _is_inside(point, grove.clearings):
				continue
			if model in TREES and _hides_a_field(Vector3(point.x, height, point.y), grove.fields):
				continue
			if not is_low and height < CLIFF_TOP and Landscape.cliff(point) >= SHEER:
				continue
			var turn := Basis(Vector3.UP, random.randf() * TAU).scaled(
				Vector3.ONE * PLANT_SCALE * random.randf_range(0.8, 1.25)
			)
			places.get_or_add(model, []).append(
				Transform3D(turn, Vector3(point.x, height, point.y))
			)
	return places


func _sow_grove(
	relief: Relief,
	tile: Rect2,
	clearings: Dictionary[Vector2, float],
	fields: PackedVector3Array,
) -> Grove:
	var grove := Grove.new()
	grove.area = tile
	grove.relief = relief
	for clearing: Vector2 in clearings:
		if tile.grow(clearings[clearing] * CLEARING_EDGE).has_point(clearing):
			grove.clearings[clearing] = clearings[clearing]
	for field: Vector3 in fields:
		if tile.grow(FIELD_SIGHT).has_point(Vector2(field.x, field.z)):
			grove.fields.append(field)
	var random := RandomNumberGenerator.new()
	random.seed = hash(tile.position)
	var sown: Dictionary[StringName, Array] = sow(grove, random, SHARES, SPACING)
	for model: StringName in sown:
		if model not in TREES:
			grove.decor[model] = sown[model]
			continue
		var ranks: PackedInt32Array = []
		for place: Transform3D in sown[model]:
			ranks.append(_add_tree(place))
		grove.trees[model] = ranks
	return grove


func _add_tree(place: Transform3D) -> int:
	var tree: int = _places.size()
	_places.append(place)
	_positions.append(Vector2(place.origin.x, place.origin.z))
	var bucket: Vector2i = _bucket_of(_positions[tree])
	if not _buckets.has(bucket):
		_buckets[bucket] = PackedInt32Array()
	_buckets[bucket].append(tree)
	return tree


static func _bucket_of(point: Vector2) -> Vector2i:
	return Vector2i((point / BUCKET).floor())


## Rayon laissé libre autour de chaque port et de chaque gisement.
static func _clearings_of(map: SeaMap) -> Dictionary[Vector2, float]:
	var clearings: Dictionary[Vector2, float] = {}
	for port: Vector2 in map.all_ports():
		clearings[port] = PORT_CLEARING
		var plan: PortPlan = map.port_plan(port)
		clearings[plan.citadel()] = PORT_CLEARING
		for wing: PortWing in plan.wings.values():
			for place: Vector2 in wing.spine():
				clearings[place] = QUAY_CLEARING
	for deposit: Deposit in map.deposits:
		if deposit.goods in FIELDS:
			clearings[deposit.position] = FIELD_CLEARING
		else:
			clearings[deposit.position] = (
				HERD_CLEARING if deposit.goods == Goods.FURS else DEPOSIT_CLEARING
			)
		var yard: FarmYard = map.farm_yard(deposit)
		clearings[yard.place] = yard.reach() + YARD_ROOM
		if yard.mill_side != 0:
			clearings[yard.mill_place()] = (
				Vector2(FarmYard.DEPTH, FarmYard.MILL_WIDTH).length() / 2.0 + YARD_ROOM
			)
		if yard.has_wheat:
			clearings[yard.bakery_place()] = (
				Vector2(FarmYard.DEPTH, yard.width).length() / 2.0 + YARD_ROOM
			)
			clearings[yard.wheat_place()] = yard.wheat_size().length() / 2.0 + YARD_ROOM
	return clearings


## Île où se trouve ce point, ou null sur une mer sans île.
func _relief_at(point: Vector2) -> Relief:
	var highest: Relief = null
	for relief: Relief in _reliefs:
		if highest == null or relief.height_at(point) > highest.height_at(point):
			highest = relief
	return highest


static func _is_dry(relief: Relief, from: Vector2, to: Vector2) -> bool:
	var length: float = from.distance_to(to)
	var walked: float = PORT_CLEARING
	while walked < length - PATH_STEP / 2.0:
		if relief.height_at(from.lerp(to, walked / length)) < FORD_DEPTH:
			return false
		walked += PATH_STEP
	return relief.height_at(to) >= LOWEST_GROUND


static func _pick(shares: Dictionary, draw: float) -> StringName:
	for model: StringName in shares:
		draw -= shares[model]
		if draw < 0.0:
			return model
	return &""


## Un arbre entre la caméra et le champ, dont la cime dépasse la ligne de vue.
static func _hides_a_field(foot: Vector3, fields: PackedVector3Array) -> bool:
	for field: Vector3 in fields:
		var gap := Vector2(foot.x - field.x, foot.z - field.z)
		var ahead: float = -gap.dot(Relief.AWAY_FROM_CAMERA)
		if ahead <= 0.0 or absf(gap.cross(Relief.AWAY_FROM_CAMERA)) > FIELD_ROOM:
			continue
		if foot.y + TREE_HEIGHT - field.y > (ahead - FIELD_ROOM) * Relief.SIGHT_SLOPE:
			return true
	return false


## La lisière est irrégulière, mais jamais plus proche que le rayon demandé.
static func _is_inside(point: Vector2, clearings: Dictionary[Vector2, float]) -> bool:
	for clearing: Vector2 in clearings:
		var radius: float = clearings[clearing]
		var distance: float = point.distance_to(clearing)
		if distance < radius * CLEARING_EDGE and distance < radius * (1.0 + Landscape.ripple(point)):
			return true
	return false
