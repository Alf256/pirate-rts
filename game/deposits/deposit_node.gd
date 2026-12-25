class_name DepositNode
extends Node3D
## Gisement posé sur une île. Son nom et son cercle s'affichent quand un port
## sélectionné peut l'exploiter.

const MODELS: Dictionary[int, PackedScene] = {
	Goods.FOOD: preload("res://assets/models/deposit_food.glb"),
	Goods.STONE: preload("res://assets/models/deposit_stone.glb"),
	Goods.SPICES: preload("res://assets/models/deposit_spices.glb"),
	Goods.GOLD: preload("res://assets/models/deposit_gold.glb"),
	Goods.FURS: preload("res://assets/models/deposit_furs.glb"),
}
const RING_RADIUS: float = 6.0
const RING_COLOR: Color = Color(1.0, 0.86, 0.45, 0.9)

@onready var _body: Node3D = $Body
@onready var _ring: RangeRing = $Ring
@onready var _label: Label3D = $Label


func _ready() -> void:
	_body.scale = Vector3.ONE * ModelScale.DEPOSIT
	SignScale.follow(self, [_label])
	_ring.show_range(RING_RADIUS, RING_COLOR)


func show_goods(goods: int) -> void:
	_body.add_child(FactionModels.create(MODELS[goods]))
	_label.text = GoodsNames.NAMES[goods]


func show_in_range(is_in_range: bool) -> void:
	_ring.visible = is_in_range
	_label.visible = is_in_range
