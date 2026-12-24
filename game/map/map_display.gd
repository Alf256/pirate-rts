class_name MapDisplay
extends Node3D
## Affiche la géographie : îles, bord Europe et limites.

## Largeur de la zone sombre au-delà de la carte.
const OUTSIDE_WIDTH: float = 1000.0
const EUROPE_LABEL_SPACING: float = 200.0
const GROUND: ShaderMaterial = preload("res://game/map/island.tres")
## Terre battue au pied d'un port, puis grève sans mangrove.
const BARE_RADIUS: float = 7.0
const HARBOR_RADIUS: float = 22.0
## Hauteur de vue au-delà de laquelle l'herbe et les fougères ne se voient plus.
const LOW_PLANTS_ZOOM: float = 55.0
## Au-delà, les arbres ne sont plus que des silhouettes.
const FINE_TREES_ZOOM: float = 36.0

## Rempli par `show_map`.
var shore: ShoreMap
var _reliefs: Array[IslandMesh] = []
## Un par carré de terre.
var _forests: Array[Vegetation] = []
var _details := Vector2i(1, 1)

@onready var _islands: Node3D = $Islands
@onready var _europe: Node3D = $Europe
@onready var _europe_band: MeshInstance3D = $Europe/Band
@onready var _europe_label: Label3D = $Europe/Label
@onready var _outside: Node3D = $Outside


func show_map(map: SeaMap) -> void:
	shore = ShoreMap.new(map.bounds)
	var clearings: Dictionary[Vector2, float] = {}
	var ports: PackedVector2Array = map.port_sites + map.start_ports
	for port: Vector2 in ports:
		clearings[port] = Vegetation.CLEARING
	for deposit: Deposit in map.deposits:
		clearings[deposit.position] = (
			Vegetation.HERD_CLEARING if deposit.goods == Goods.FURS else Vegetation.DEPOSIT_CLEARING
		)
	_paint_landscapes(map, ports)
	Vegetation.load_models()
	for index: int in map.islands.size():
		var relief: IslandMesh = _raise_island(index, map, ports)
		_reliefs.append(relief)
		relief.trace_shore(shore)
		var island := MeshInstance3D.new()
		island.mesh = relief.mesh
		island.material_override = GROUND
		_islands.add_child(island)
		for tile: Rect2 in Vegetation.tiles(relief):
			var forest := Vegetation.new()
			forest.grow(relief, tile, clearings)
			_forests.append(forest)
			_islands.add_child(forest)
	_place_europe(map)
	_place_outside(map.bounds)


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var details := Vector2i(
		int(camera.size < LOW_PLANTS_ZOOM), int(camera.size < FINE_TREES_ZOOM)
	)
	if details == _details:
		return
	_details = details
	for forest: Vegetation in _forests:
		forest.show_details(details.x == 1, details.y == 1)


## Hauteur affichée du sol, à appeler après `show_map`.
func ground_height(point: Vector2) -> float:
	var height: float = IslandMesh.SEABED
	for relief: IslandMesh in _reliefs:
		height = maxf(height, relief.height_at(point))
	return height


## Coupe la végétation à cet endroit, pour bâtir ou passer.
func clear_ground(center: Vector2, radius: float) -> void:
	for forest: Vegetation in _forests:
		forest.clear(center, radius)


## Donne au sol les images du paysage. Les marques entourent les ports.
func _paint_landscapes(map: SeaMap, ports: PackedVector2Array) -> void:
	var area: Rect2 = shore.area
	var size := Vector2i(area.size / Landscape.PIXEL)
	var marks := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGB8)
	for port: Vector2 in ports:
		_mark_port(marks, port)
	GROUND.set_shader_parameter(&"marks", ImageTexture.create_from_image(marks))
	GROUND.set_shader_parameter(
		&"moisture_map", ImageTexture.create_from_image(Landscape.moisture_image(area))
	)
	GROUND.set_shader_parameter(
		&"swamp_map", ImageTexture.create_from_image(Landscape.swamp_image(area))
	)
	GROUND.set_shader_parameter(
		&"map_area", Vector4(area.position.x, area.position.y, area.size.x, area.size.y)
	)


## Rouge : terre battue. Vert : grève sans mangrove.
func _mark_port(marks: Image, port: Vector2) -> void:
	var middle: Vector2 = (port - shore.area.position) / Landscape.PIXEL
	var reach: Vector2 = Vector2.ONE * HARBOR_RADIUS / Landscape.PIXEL
	var pixels := Rect2i(middle - reach, reach * 2.0 + Vector2.ONE).intersection(
		Rect2i(Vector2i.ZERO, marks.get_size())
	)
	for y: int in range(pixels.position.y, pixels.end.y):
		for x: int in range(pixels.position.x, pixels.end.x):
			# Les images se lisent au centre des pixels.
			var point: Vector2 = shore.area.position + (Vector2(x, y) + Vector2(0.5, 0.5)) * Landscape.PIXEL
			var before: Color = marks.get_pixel(x, y)
			var distance: float = point.distance_to(port)
			marks.set_pixel(x, y, Color(
				maxf(before.r, 1.0 - distance / BARE_RADIUS),
				maxf(before.g, smoothstep(HARBOR_RADIUS, IslandMesh.PORT_RADIUS, distance)),
				0.0
			))


func _raise_island(index: int, map: SeaMap, ports: PackedVector2Array) -> IslandMesh:
	var outline: PackedVector2Array = map.islands[index]
	var terraces: PackedVector2Array = []
	for deposit: Deposit in map.deposits:
		if SeaMap.is_inside(deposit.position, outline):
			terraces.append(deposit.position)
	var plains: Array[Plain] = map.plains.filter(
		func(plain: Plain) -> bool: return SeaMap.is_inside(plain.position, outline)
	)
	return IslandMesh.new(outline, index, shore.area, terraces, plains, ports)


func _place_europe(map: SeaMap) -> void:
	var width: float = Balance.new().europe_edge_width
	_europe_band.scale = Vector3(width, 1.0, map.bounds.size.y)
	_europe_band.position = MapSpace.to_scene(
		Vector2(map.europe_edge_x() - width / 2.0, map.bounds.get_center().y)
	) + Vector3.UP * 0.3
	var count: int = floori(map.bounds.size.y / EUROPE_LABEL_SPACING)
	for index: int in count:
		var label: Label3D = _europe_label.duplicate()
		label.visible = true
		label.position = Vector3(
			map.europe_edge_x() - width / 2.0,
			label.position.y,
			map.bounds.position.y + (index + 0.5) * map.bounds.size.y / count
		)
		_europe.add_child(label)


## Quatre bandes sombres autour de la carte.
func _place_outside(bounds: Rect2) -> void:
	var outer: Rect2 = bounds.grow(OUTSIDE_WIDTH)
	var bands: Array[Rect2] = [
		Rect2(outer.position, Vector2(outer.size.x, OUTSIDE_WIDTH)),
		Rect2(outer.position.x, bounds.end.y, outer.size.x, OUTSIDE_WIDTH),
		Rect2(outer.position.x, bounds.position.y, OUTSIDE_WIDTH, bounds.size.y),
		Rect2(bounds.end.x, bounds.position.y, OUTSIDE_WIDTH, bounds.size.y),
	]
	for index: int in bands.size():
		var band: MeshInstance3D = _outside.get_child(index)
		band.scale = Vector3(bands[index].size.x, 1.0, bands[index].size.y)
		band.position = MapSpace.to_scene(bands[index].get_center()) + Vector3.UP * 0.2
