class_name ShoreMap
extends RefCounted
## Distance à la côte autour des îles, en image. La mer la lit pour placer l'eau
## turquoise et l'écume.

## Au-delà, l'eau est au plus profond.
const REACH: float = 45.0
const CELL_SIZE: float = IslandMesh.CELL_SIZE

## Partie de la carte couverte par l'image.
var area: Rect2

var _image: Image


func _init(bounds: Rect2) -> void:
	area = bounds.grow(REACH)
	area.position = area.position.snapped(Vector2.ONE * CELL_SIZE)
	var cells := Vector2i((area.size / CELL_SIZE).ceil())
	area.size = Vector2(cells) * CELL_SIZE
	_image = Image.create_empty(cells.x, cells.y, false, Image.FORMAT_R8)
	_image.fill(Color.WHITE)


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
