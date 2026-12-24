class_name GoodsIcon
extends Sprite3D
## Marchandise qu'exporte une civilisation, tournée vers la caméra. Les pirates
## n'en exportent pas.

const TEXTURES: Dictionary[int, Texture2D] = {
	Faction.ENGLISH: preload("res://assets/hud/spices.png"),
	Faction.FRENCH: preload("res://assets/hud/furs.png"),
	Faction.SPANISH: preload("res://assets/hud/gold.png"),
}


func _init(height: float, size: float) -> void:
	position.y = height
	pixel_size = size / 256.0
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true


func show_faction(faction: int) -> void:
	texture = TEXTURES.get(faction)
