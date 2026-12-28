class_name GoodsIcon
extends Sprite3D
## Icône d'une ressource, tournée vers la caméra.

const TEXTURES: Dictionary[int, Texture2D] = {
	Goods.GOLD: preload("res://assets/hud/gold.png"),
	Goods.FURS: preload("res://assets/hud/furs.png"),
	Goods.RUM: preload("res://assets/hud/rum.png"),
	Goods.WOOD: preload("res://assets/hud/wood.png"),
	Goods.SPICES: preload("res://assets/hud/spices.png"),
	Goods.FOOD: preload("res://assets/hud/food.png"),
	Goods.STONE: preload("res://assets/hud/stone.png"),
	Goods.CLOTH: preload("res://assets/hud/cloth.png"),
	Goods.GUNPOWDER: preload("res://assets/hud/gunpowder.png"),
	Goods.WHALE_OIL: preload("res://assets/hud/whale_oil.svg"),
	Goods.INDIGO: preload("res://assets/hud/indigo.svg"),
	Goods.HAPPINESS: preload("res://assets/hud/happiness.png"),
}


func _init(height: float, size: float) -> void:
	position.y = height
	pixel_size = size / 256.0
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true


func show_goods(goods: int) -> void:
	texture = TEXTURES.get(goods)
