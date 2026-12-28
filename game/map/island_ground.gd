class_name IslandGround
extends Node3D
## Sol d'une île, en carrés : seuls ceux que touche un nouveau bâtiment sont refaits, et
## ceux qui sont hors de l'écran ne sont pas dessinés. Un bloc troué par un boulet a son propre
## maillage : le trou suivant ne refait que lui.

## Côté d'un carré, en pas du relief.
const TILE: int = 32
const MATERIAL: ShaderMaterial = preload("res://game/map/island.tres")

## Mouvement d'un bloc vers sa nouvelle forme : l'ancienne est dans `CUSTOM0`, voir
## `island.gdshader`.
class Settling:
	extends RefCounted
	## Ce qu'il reste de l'ancienne forme, de 1 à 0.
	var share: float = 1.0
	var pace: float


const LAG_SIZE: int = 4
const LAG_FORMAT: int = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT

var _relief: Relief
var _ground: LevelledGround
var _tiles: Dictionary[Vector2i, MeshInstance3D] = {}
var _blocks: Dictionary[Vector2i, MeshInstance3D] = {}
## Blocs troués, et ce qui reste à refaire : un maillage par image.
var _dug: Dictionary[Vector2i, bool] = {}
var _late_blocks: Array[Vector2i] = []
## Secondes que met chacun à prendre sa nouvelle forme, sinon il la prend d'un coup.
var _paces: Dictionary[Vector2i, float] = {}
var _moving: Dictionary[Vector2i, Settling] = {}
var _arrays: Dictionary[Vector2i, Array] = {}
var _late_tiles: Array[Vector2i] = []


func _init(relief: Relief, ground: LevelledGround) -> void:
	_relief = relief
	_ground = ground
	var count: Vector2i = relief.grid_size() - Vector2i.ONE
	for row: int in ceili(count.y / float(TILE)):
		for column: int in ceili(count.x / float(TILE)):
			var mesh: ArrayMesh = _mesh_of(Vector2i(column, row))
			if mesh == null:
				continue
			var tile := MeshInstance3D.new()
			tile.mesh = mesh
			tile.material_override = MATERIAL
			_tiles[Vector2i(column, row)] = tile
			add_child(tile)


## Refait le sol des carrés qui touchent `area`.
func relevel(area: Rect2) -> void:
	var side: float = TILE * Relief.STEP
	for tile: Vector2i in _tiles:
		if Rect2(_relief.area().position + Vector2(tile) * side, Vector2.ONE * side).intersects(area):
			_tiles[tile].mesh = _mesh_of(tile)
	for block: Vector2i in _dug:
		if _area_of(block).intersects(area) and block not in _late_blocks:
			_late_blocks.append(block)


## La terre a changé de forme à cette place. Le sol suit dans les images suivantes, et met
## `pace` secondes à la prendre.
func dig(area: Rect2, pace: float = 0.0) -> void:
	if not _relief.area().intersects(area):
		return
	var side: float = IslandMesh.BLOCK * Relief.STEP
	var first := Vector2i(((area.position - _relief.area().position) / side).floor())
	var last := Vector2i(((area.end - _relief.area().position) / side).floor())
	for row: int in range(maxi(first.y, 0), last.y + 1):
		for column: int in range(maxi(first.x, 0), last.x + 1):
			var block := Vector2i(column, row)
			_paces[block] = pace
			if block not in _late_blocks:
				_late_blocks.append(block)


func _process(delta: float) -> void:
	_settle(delta)
	if not _late_blocks.is_empty():
		_show_block(_late_blocks.pop_front() as Vector2i)
	elif not _late_tiles.is_empty():
		var tile: Vector2i = _late_tiles.pop_front()
		_tiles[tile].mesh = _mesh_of(tile)
		for block: Vector2i in _dug:
			if block * IslandMesh.BLOCK / TILE == tile:
				_blocks[block].show()


## Le bloc attend, caché, que le carré qui le couvrait lui laisse la place.
func _show_block(block: Vector2i) -> void:
	var cells := Rect2i(block * IslandMesh.BLOCK, Vector2i.ONE * IslandMesh.BLOCK).intersection(
		Rect2i(Vector2i.ZERO, _relief.grid_size() - Vector2i.ONE)
	)
	var arrays: Array = IslandMesh.arrays_of(_relief, cells, _ground) if cells.has_area() else []
	var tile: Vector2i = block * IslandMesh.BLOCK / TILE
	if arrays.is_empty() or not _tiles.has(tile):
		return
	if not _blocks.has(block):
		var patch := MeshInstance3D.new()
		patch.material_override = MATERIAL
		patch.hide()
		_blocks[block] = patch
		_dug[block] = true
		add_child(patch)
		if tile not in _late_tiles:
			_late_tiles.append(tile)
	var pace: float = _paces.get(block, 0.0)
	_paces.erase(block)
	if pace > 0.0:
		arrays[Mesh.ARRAY_CUSTOM0] = _lag(block, arrays)
		_moving[block] = Settling.new()
		_moving[block].pace = pace
	else:
		_moving.erase(block)
	_arrays[block] = arrays
	_blocks[block].mesh = IslandMesh.mesh_of(arrays, LAG_FORMAT if pace > 0.0 else 0)
	_blocks[block].set_instance_shader_parameter(&"settling", 1.0 if pace > 0.0 else 0.0)


func _settle(delta: float) -> void:
	for block: Vector2i in _moving.keys():
		var settling: Settling = _moving[block]
		settling.share = maxf(settling.share - delta / settling.pace, 0.0)
		_blocks[block].set_instance_shader_parameter(&"settling", settling.share)
		if settling.share == 0.0:
			_moving.erase(block)


## Pour chaque point : ce qui le sépare de la hauteur qu'on voit, puis la pente (x et z) et le sol
## d'origine (rouge) qu'on y voit.
func _lag(block: Vector2i, arrays: Array) -> PackedFloat32Array:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var slopes: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var lag: PackedFloat32Array = []
	lag.resize(points.size() * LAG_SIZE)
	var old: Array = _arrays.get(block, [])
	if old.is_empty():
		old = [PackedVector3Array(), PackedVector3Array()]
		old.resize(Mesh.ARRAY_MAX)
	var old_points: PackedVector3Array = old[Mesh.ARRAY_VERTEX]
	var old_slopes: PackedVector3Array = old[Mesh.ARRAY_NORMAL]
	var old_colors: PackedColorArray = old[Mesh.ARRAY_COLOR] if old[Mesh.ARRAY_COLOR] != null else []
	var share: float = _moving[block].share if _moving.has(block) else 0.0
	var old_lag: PackedFloat32Array = (
		old[Mesh.ARRAY_CUSTOM0] if share > 0.0 else PackedFloat32Array()
	)
	# Mêmes carrés troués : mêmes points, dans le même ordre. Sinon, on les retrouve par leur place.
	var is_same: bool = old_points.size() == points.size()
	var places: Dictionary[Vector2, int] = {}
	if not is_same:
		for index: int in old_points.size():
			places[Vector2(old_points[index].x, old_points[index].z)] = index
	for index: int in points.size():
		var point: Vector3 = points[index]
		var first: int = index * LAG_SIZE
		var before: int = index if is_same else places.get(Vector2(point.x, point.z), -1)
		# Un sol encore entier : il part de sa hauteur sans trou.
		var height: float = point.y - _ground.shaped.rise_at(Vector2(point.x, point.z))
		var slope: Vector3 = slopes[index]
		var whole: float = 1.0
		if before >= 0:
			height = old_points[before].y
			slope = old_slopes[before]
			whole = old_colors[before].r if not old_colors.is_empty() else 1.0
			if share > 0.0:
				height += old_lag[before * LAG_SIZE] * share
				slope.x = lerpf(slope.x, old_lag[before * LAG_SIZE + 1], share)
				slope.z = lerpf(slope.z, old_lag[before * LAG_SIZE + 2], share)
				whole = lerpf(whole, old_lag[before * LAG_SIZE + 3], share)
		lag[first] = height - point.y
		lag[first + 1] = slope.x
		lag[first + 2] = slope.z
		lag[first + 3] = whole
	return lag


func _area_of(block: Vector2i) -> Rect2:
	var side: float = IslandMesh.BLOCK * Relief.STEP
	return Rect2(_relief.area().position + Vector2(block) * side, Vector2.ONE * side)


func _mesh_of(tile: Vector2i) -> ArrayMesh:
	var cells := Rect2i(tile * TILE, Vector2i.ONE * TILE).intersection(
		Rect2i(Vector2i.ZERO, _relief.grid_size() - Vector2i.ONE)
	)
	return IslandMesh.build(_relief, cells, _ground, _dug)
