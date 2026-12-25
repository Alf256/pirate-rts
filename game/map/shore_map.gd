class_name ShoreMap
extends RefCounted
## Distance à la côte autour des îles, en image. La mer la lit pour placer l'eau
## turquoise et l'écume.

## Au-delà, l'eau est au plus profond.
const REACH: float = Relief.SEA_REACH
const CELL_SIZE: float = Relief.CELL_SIZE

## Partie de la carte couverte par l'image.
var area: Rect2

var _image: Image


func _init(bounds: Rect2) -> void:
	area = Relief.sea_around(bounds)
	var cells := Vector2i(area.size / CELL_SIZE)
	_image = Image.create_empty(cells.x, cells.y, false, Image.FORMAT_RF)
	_image.fill(Color.WHITE)


func add_island(relief: Relief) -> void:
	var distances: Dictionary[Vector2, float] = relief.shore_distances()
	for point: Vector2 in distances:
		add(point, distances[point])


## `distance` est négative à l'intérieur des terres.
func add(point: Vector2, distance: float) -> void:
	var cell := Vector2i(((point - area.position) / CELL_SIZE).round())
	if not Rect2i(Vector2i.ZERO, _image.get_size()).has_point(cell):
		return
	var share: float = clampf(distance / REACH, 0.0, 1.0)
	if share < _image.get_pixelv(cell).r:
		_image.set_pixelv(cell, Color(share, 0.0, 0.0))


func texture() -> ImageTexture:
	return ImageTexture.create_from_image(_image)


## Donne à un shader la distance à la côte.
func show_on(material: ShaderMaterial) -> void:
	material.set_shader_parameter(&"shore", texture())
	material.set_shader_parameter(
		&"shore_area", Vector4(area.position.x, area.position.y, area.size.x, area.size.y)
	)
	material.set_shader_parameter(&"shore_reach", REACH)
