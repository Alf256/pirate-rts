class_name MapDisplay
extends Node3D
## Affiche la géographie : îles, bord Europe et limites.

## Largeur de la zone sombre au-delà de la carte.
const OUTSIDE_WIDTH: float = 1000.0
const EUROPE_LABEL_SPACING: float = 200.0

## Rempli par `show_map`.
var shore: ShoreMap
var _reliefs: Array[IslandMesh] = []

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
	for plain: Plain in map.plains:
		clearings[plain.position] = plain.radius
	for index: int in map.islands.size():
		var terraces: PackedVector2Array = []
		for deposit: Deposit in map.deposits:
			if SeaMap.is_inside(deposit.position, map.islands[index]):
				terraces.append(deposit.position)
		var plains: Array[Plain] = map.plains.filter(
			func(plain: Plain) -> bool: return SeaMap.is_inside(plain.position, map.islands[index])
		)
		var relief := IslandMesh.new(map.islands[index], index, shore, terraces, plains, ports)
		_reliefs.append(relief)
		var island := MeshInstance3D.new()
		island.mesh = relief.mesh
		_islands.add_child(island)
		var vegetation := Vegetation.new()
		vegetation.grow(relief, clearings, index)
		_islands.add_child(vegetation)
	_place_europe(map)
	_place_outside(map.bounds)


## Hauteur affichée du sol, à appeler après `show_map`.
func ground_height(point: Vector2) -> float:
	var height: float = IslandMesh.SEABED
	for relief: IslandMesh in _reliefs:
		height = maxf(height, relief.height_at(point))
	return height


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
