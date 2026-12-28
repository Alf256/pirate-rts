class_name IslandGround
extends Node3D
## Sol d'une île, en carrés : seuls ceux que touche un nouveau bâtiment sont refaits, et
## ceux qui sont hors de l'écran ne sont pas dessinés. Un bloc troué par un boulet a son propre
## maillage : le trou suivant ne refait que lui.

## Côté d'un carré, en pas du relief.
const TILE: int = 32
const MATERIAL: ShaderMaterial = preload("res://game/map/island.tres")

var _relief: Relief
var _ground: LevelledGround
var _tiles: Dictionary[Vector2i, MeshInstance3D] = {}
var _blocks: Dictionary[Vector2i, MeshInstance3D] = {}
## Blocs troués, et ce qui reste à refaire : un maillage par image.
var _dug: Dictionary[Vector2i, bool] = {}
var _late_blocks: Array[Vector2i] = []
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


## La terre a changé de forme à cette place. Le sol suit dans les images suivantes.
func dig(area: Rect2) -> void:
	if not _relief.area().intersects(area):
		return
	var side: float = IslandMesh.BLOCK * Relief.STEP
	var first := Vector2i(((area.position - _relief.area().position) / side).floor())
	var last := Vector2i(((area.end - _relief.area().position) / side).floor())
	for row: int in range(maxi(first.y, 0), last.y + 1):
		for column: int in range(maxi(first.x, 0), last.x + 1):
			var block := Vector2i(column, row)
			if block not in _late_blocks:
				_late_blocks.append(block)


func _process(_delta: float) -> void:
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
	var mesh: ArrayMesh = IslandMesh.build(_relief, cells, _ground) if cells.has_area() else null
	var tile: Vector2i = block * IslandMesh.BLOCK / TILE
	if mesh == null or not _tiles.has(tile):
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
	_blocks[block].mesh = mesh


func _area_of(block: Vector2i) -> Rect2:
	var side: float = IslandMesh.BLOCK * Relief.STEP
	return Rect2(_relief.area().position + Vector2(block) * side, Vector2.ONE * side)


func _mesh_of(tile: Vector2i) -> ArrayMesh:
	var cells := Rect2i(tile * TILE, Vector2i.ONE * TILE).intersection(
		Rect2i(Vector2i.ZERO, _relief.grid_size() - Vector2i.ONE)
	)
	return IslandMesh.build(_relief, cells, _ground, _dug)
