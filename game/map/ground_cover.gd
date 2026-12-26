class_name GroundCover
extends Node3D
## Détails du sol : herbes, fleurs, cailloux et bois mort. Ils ne se voient que de près,
## donc ils ne poussent qu'autour de la caméra, quelques carrés de terre par image.

## Hauteur de vue au-delà de laquelle ces détails ne se voient plus.
const ZOOM: float = 50.0
const TILE: float = 16.0
const TILES_PER_FRAME: int = 3
## Écart moyen entre deux détails.
const SPACING: float = 1.1
## Place laissée aux quais d'un port, puis à un gisement.
const PORT_CLEARING: float = 5.0
const DEPOSIT_CLEARING: float = 6.0
## Part des places occupées par chaque détail ; le reste est nu.
const DETAILS: Dictionary[int, Dictionary] = {
	Landscape.Kind.BEACH: {&"pebbles": 0.07, &"twigs": 0.03, &"herbs": 0.03},
	Landscape.Kind.PALMS: {
		&"herbs": 0.34, &"wildflowers": 0.03, &"twigs": 0.08, &"pebbles": 0.05,
	},
	Landscape.Kind.JUNGLE: {
		&"herbs": 0.3, &"twigs": 0.12, &"wildflowers": 0.05, &"pebbles": 0.04,
	},
	Landscape.Kind.MEADOW: {
		&"herbs": 0.46, &"wildflowers": 0.09, &"pebbles": 0.03, &"twigs": 0.02,
	},
	Landscape.Kind.SAVANNA: {&"dry_grass": 0.16, &"pebbles": 0.08, &"twigs": 0.05},
	Landscape.Kind.MANGROVE: {&"twigs": 0.12, &"herbs": 0.1},
	Landscape.Kind.CLIFF: {&"pebbles": 0.12},
}

var _reliefs: Array[Relief] = []
var _ground: LevelledGround
## Rayon laissé nu autour de chaque port, gisement et bâtiment.
var _clearings: Dictionary[Vector2, float] = {}
## Île de chaque carré déjà regardé ; null en pleine mer.
var _lands: Dictionary[Vector2i, Relief] = {}
## Ce qui a poussé, par carré.
var _grown: Dictionary[Vector2i, Node3D] = {}
## Carrés à l'écran qui attendent leur tour.
var _waiting: Array[Vector2i] = []
var _seen := Rect2()
var _on_screen := Transform2D()


func setup(map: SeaMap, ground: LevelledGround) -> void:
	_ground = ground
	Vegetation.load_models()
	_reliefs = map.reliefs()
	for port: Vector2 in map.all_ports():
		_clearings[port] = PORT_CLEARING
	for deposit: Deposit in map.deposits:
		_clearings[deposit.position] = DEPOSIT_CLEARING


func _process(_delta: float) -> void:
	var camera: MatchCamera = get_viewport().get_camera_3d() as MatchCamera
	if camera == null:
		return
	visible = camera.size < ZOOM
	if not visible:
		return
	show_area(camera.visible_area(), camera.screen_from_map())
	for _turn: int in mini(TILES_PER_FRAME, _waiting.size()):
		_grow(_waiting.pop_back())


## Partie du plan de l'écran à garnir, petit à petit. `on_screen` : de la carte vers ce plan.
func show_area(area: Rect2, on_screen: Transform2D) -> void:
	if area == _seen and on_screen == _on_screen:
		return
	_seen = area
	_on_screen = on_screen
	var wanted: Array[Vector2i] = _tiles_in(area)
	for tile: Vector2i in _grown.keys():
		if tile not in wanted:
			_remove(tile)
	_waiting = wanted.filter(func(tile: Vector2i) -> bool: return tile not in _grown)


## Un bâtiment occupe maintenant cette place.
func clear(center: Vector2, radius: float) -> void:
	_clearings[center] = maxf(radius, _clearings.get(center, 0.0))
	for tile: Vector2i in _grown.keys():
		if _area_of(tile).grow(radius * Forest.CLEARING_EDGE).has_point(center):
			_remove(tile)
			_waiting.append(tile)


## Le sol de cette partie de la carte vient d'être aplani : ses détails repoussent dessus.
func relevel(area: Rect2) -> void:
	for tile: Vector2i in _grown.keys():
		if _area_of(tile).intersects(area):
			_remove(tile)
			_waiting.append(tile)


## Un sommet paraît plus haut à l'écran que le rivage à la même place : la recherche
## descend donc plus bas que l'écran.
func _tiles_in(area: Rect2) -> Array[Vector2i]:
	var rise: float = Vector2(MatchCamera.OFFSET.x, MatchCamera.OFFSET.z).length() / MatchCamera.OFFSET.length()
	var reach: Rect2 = area.grow(TILE * 0.75)
	var searched: Rect2 = _on_screen.affine_inverse() * reach.grow_side(
		SIDE_BOTTOM, Relief.PEAK_HEIGHT * rise
	)
	var found: Array[Vector2i] = []
	var last := Vector2i((searched.end / TILE).floor())
	for column: int in range(floori(searched.position.x / TILE), last.x + 1):
		for row: int in range(floori(searched.position.y / TILE), last.y + 1):
			var tile := Vector2i(column, row)
			var relief: Relief = _land_of(tile)
			if relief == null:
				continue
			var middle: Vector2 = _area_of(tile).get_center()
			var on_screen: Vector2 = _on_screen * middle
			on_screen.y -= maxf(relief.height_at(middle), 0.0) * rise
			if reach.has_point(on_screen):
				found.append(tile)
	return found


func _land_of(tile: Vector2i) -> Relief:
	if not _lands.has(tile):
		var area: Rect2 = _area_of(tile)
		_lands[tile] = null
		for relief: Relief in _reliefs:
			if relief.area().intersects(area) and relief.has_land(area.intersection(relief.area())):
				_lands[tile] = relief
				break
	return _lands[tile]


func _grow(tile: Vector2i) -> void:
	var grove := Forest.Grove.new()
	grove.area = _area_of(tile)
	grove.relief = _land_of(tile)
	for clearing: Vector2 in _clearings:
		if grove.area.grow(_clearings[clearing] * Forest.CLEARING_EDGE).has_point(clearing):
			grove.clearings[clearing] = _clearings[clearing]
	# Le même carré repousse toujours pareil quand la caméra y revient.
	var random := RandomNumberGenerator.new()
	random.seed = hash(tile)
	var details: Dictionary[StringName, Array] = Forest.sow(grove, random, DETAILS, SPACING, true)
	var plants := Node3D.new()
	var is_levelled: bool = _ground.touches(grove.area)
	for model: StringName in details:
		var places: Array = details[model]
		if is_levelled:
			places = places.map(func(place: Transform3D) -> Transform3D:
				var natural: float = grove.relief.height_at(MapSpace.to_map(place.origin))
				place.origin.y += _ground.height_at(MapSpace.to_map(place.origin), natural) - natural
				return place
			)
		plants.add_child(Vegetation.stand(model, places))
	add_child(plants)
	_grown[tile] = plants


func _remove(tile: Vector2i) -> void:
	_grown[tile].free()
	_grown.erase(tile)


static func _area_of(tile: Vector2i) -> Rect2:
	return Rect2(Vector2(tile) * TILE, Vector2.ONE * TILE)
