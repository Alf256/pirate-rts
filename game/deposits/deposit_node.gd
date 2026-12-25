class_name DepositNode
extends Node3D
## Gisement posé sur une île : sauvage, puis en chantier, puis exploité. Son nom et
## son cercle s'affichent quand un port sélectionné peut l'exploiter.

enum { WILD, WORKSITE, OPENED }

const WILD_MODELS: Dictionary[int, PackedScene] = {
	Goods.FOOD: preload("res://assets/models/wild_food.glb"),
	Goods.STONE: preload("res://assets/models/wild_stone.glb"),
	Goods.SPICES: preload("res://assets/models/wild_spices.glb"),
	Goods.GOLD: preload("res://assets/models/wild_gold.glb"),
	Goods.FURS: preload("res://assets/models/wild_furs.glb"),
}
const OPENED_MODELS: Dictionary[int, PackedScene] = {
	Goods.FOOD: preload("res://assets/models/deposit_food.glb"),
	Goods.STONE: preload("res://assets/models/deposit_stone.glb"),
	Goods.SPICES: preload("res://assets/models/deposit_spices.glb"),
	Goods.GOLD: preload("res://assets/models/deposit_gold.glb"),
	Goods.FURS: preload("res://assets/models/deposit_furs.glb"),
}
const RING_RADIUS: float = 9.0
const RING_COLOR: Color = Color(1.0, 0.86, 0.45, 0.9)

## Devant la ressource, du côté de la caméra.
const SITE_PLACE: Vector3 = Vector3(0.0, 0.0, 3.0)
const SITE_SCALE: float = 1.3

var _goods: int
var _state: int = -1

@onready var _body: Node3D = $Body
@onready var _ring: RangeRing = $Ring
@onready var _label: Label3D = $Label


func _ready() -> void:
	_body.scale = Vector3.ONE * ModelScale.DEPOSIT
	SignScale.follow(self, [_label])
	_ring.show_range(RING_RADIUS, RING_COLOR)


func show_goods(goods: int) -> void:
	_goods = goods
	show_state(WILD)


func show_state(state: int) -> void:
	if state == _state:
		return
	_state = state
	for model: Node in _body.get_children():
		model.queue_free()
	_body.add_child(FactionModels.create(
		OPENED_MODELS[_goods] if state == OPENED else WILD_MODELS[_goods]
	))
	if state == WORKSITE:
		var site: Node3D = FactionModels.create(FactionModels.BUILDING_SITE)
		site.position = SITE_PLACE
		site.scale = Vector3.ONE * SITE_SCALE
		_body.add_child(site)
	_label.text = GoodsNames.NAMES[_goods]
	if state == WILD:
		_label.text += "\n%s à bâtir : %s" % [
			Deposit.EXPLOITATIONS[_goods], Cost.text(Balance.new().opening_cost)
		]


func state() -> int:
	return _state


func show_in_range(is_in_range: bool) -> void:
	_ring.visible = is_in_range
	_label.visible = is_in_range
