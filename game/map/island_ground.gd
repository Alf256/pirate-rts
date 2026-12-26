class_name IslandGround
extends Node3D
## Sol d'une île, en carrés : seuls ceux que touche un nouveau bâtiment sont refaits, et
## ceux qui sont hors de l'écran ne sont pas dessinés.

## Côté d'un carré, en pas du relief.
const TILE: int = 32
const MATERIAL: ShaderMaterial = preload("res://game/map/island.tres")

var _relief: Relief
var _ground: LevelledGround
var _tiles: Dictionary[Vector2i, MeshInstance3D] = {}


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


func _mesh_of(tile: Vector2i) -> ArrayMesh:
	var cells := Rect2i(tile * TILE, Vector2i.ONE * TILE).intersection(
		Rect2i(Vector2i.ZERO, _relief.grid_size() - Vector2i.ONE)
	)
	return IslandMesh.build(_relief, cells, _ground)
