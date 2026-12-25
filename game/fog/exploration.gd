class_name Exploration
extends RefCounted
## Ce que le joueur a déjà vu de la carte. Purement visuel : l'hôte n'en sait rien et
## aucun ordre n'en dépend.

const CELL_SIZE: float = 8.0
## L'image retient la distance au bord de la zone vue, jusqu'à cette limite.
const REACH: float = 32.0
## Un regard porté d'à peine plus loin n'apprend rien.
const STEP: float = 4.0

var area: Rect2

var _cells: Vector2i
## Distance au bord de la zone vue, positive dedans : de 0 (-REACH) à 255 (+REACH).
var _depths: PackedByteArray = []
var _looks: Dictionary[Vector3i, bool] = {}
var _texture: ImageTexture
var _is_changed: bool = false


func _init(bounds: Rect2) -> void:
	_cells = Vector2i((bounds.size / CELL_SIZE).ceil()) + Vector2i.ONE
	# Les valeurs sont au centre des cases.
	area = Rect2(bounds.position - Vector2.ONE * CELL_SIZE / 2.0, Vector2(_cells) * CELL_SIZE)
	_depths.resize(_cells.x * _cells.y)
	_texture = ImageTexture.create_from_image(_image())


## Retient ce qu'on voit de `point` jusqu'à `sight`.
func look(point: Vector2, sight: float) -> void:
	var key := Vector3i(roundi(point.x / STEP), roundi(point.y / STEP), roundi(sight))
	if _looks.has(key):
		return
	_looks[key] = true
	var here: Vector2 = _cell(point)
	var span: float = (sight + REACH) / CELL_SIZE
	var top: int = maxi(ceili(here.y - span), 0)
	var bottom: int = mini(floori(here.y + span), _cells.y - 1)
	for y: int in range(top, bottom + 1):
		var across: float = sqrt(maxf(span * span - (y - here.y) * (y - here.y), 0.0))
		var left: int = maxi(ceili(here.x - across), 0)
		var right: int = mini(floori(here.x + across), _cells.x - 1)
		for x: int in range(left, right + 1):
			var depth: float = sight - here.distance_to(Vector2(x, y)) * CELL_SIZE
			var value: int = mini(int((depth / REACH + 1.0) * 127.5), 255)
			var index: int = y * _cells.x + x
			if value > _depths[index]:
				_depths[index] = value
	_is_changed = true


func is_known(point: Vector2) -> bool:
	var cell := Vector2i(_cell(point).round())
	if not Rect2i(Vector2i.ZERO, _cells).has_point(cell):
		return false
	return _depths[cell.y * _cells.x + cell.x] >= 128


func texture() -> ImageTexture:
	if _is_changed:
		_is_changed = false
		_texture.update(_image())
	return _texture


## Donne à un shader de brouillard ce que le joueur a déjà vu.
func show_on(material: ShaderMaterial) -> void:
	material.set_shader_parameter(&"known", texture())
	material.set_shader_parameter(
		&"known_area", Vector4(area.position.x, area.position.y, area.size.x, area.size.y)
	)
	material.set_shader_parameter(&"known_reach", REACH)


func _cell(point: Vector2) -> Vector2:
	return (point - area.position) / CELL_SIZE - Vector2(0.5, 0.5)


func _image() -> Image:
	return Image.create_from_data(_cells.x, _cells.y, false, Image.FORMAT_L8, _depths)
