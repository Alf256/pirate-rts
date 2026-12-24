class_name GoodsIcon
extends Sprite3D
## Icône d'une ressource, tournée vers la caméra.

const TEXTURES: Dictionary[int, Texture2D] = {
	Goods.GOLD: preload("res://assets/hud/gold.png"),
	Goods.FURS: preload("res://assets/hud/furs.png"),
	Goods.RUM: preload("res://assets/hud/rum.svg"),
	Goods.WOOD: preload("res://assets/hud/wood.svg"),
}


func _init(height: float, size: float) -> void:
	position.y = height
	pixel_size = size / 256.0
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true


func show_goods(goods: int) -> void:
	texture = TEXTURES.get(goods)
