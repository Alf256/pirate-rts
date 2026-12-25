class_name DepositNode
extends Node3D
## Gisement posé sur une île : sauvage, puis en chantier, puis exploité. Son nom et
## son cercle s'affichent quand un port sélectionné peut l'exploiter.

enum { WILD, WORKSITE, OPENED }

const WILD_MODELS: Dictionary[int, PackedScene] = {
	Goods.FOOD: preload("res://assets/v3/models/food_wild.glb"),
	Goods.STONE: preload("res://assets/v3/models/stone_wild.glb"),
	Goods.SPICES: preload("res://assets/v3/models/spices_wild.glb"),
	Goods.GOLD: preload("res://assets/v3/models/gold_wild.glb"),
	Goods.FURS: preload("res://assets/v3/models/furs_wild.glb"),
}
const OPENED_MODELS: Dictionary[int, PackedScene] = {
	Goods.FOOD: preload("res://assets/v3/models/food_built.glb"),
	Goods.STONE: preload("res://assets/v3/models/stone_built.glb"),
	Goods.SPICES: preload("res://assets/v3/models/spices_built.glb"),
	Goods.GOLD: preload("res://assets/v3/models/gold_built.glb"),
	Goods.FURS: preload("res://assets/v3/models/furs_built.glb"),
}
const WORKSITE_MODEL: PackedScene = preload("res://assets/v3/models/worksite.glb")
## Enfonce le socle d'herbe des modèles : le vrai sol de l'île passe par-dessus.
const SINK: float = 0.12
const RING_RADIUS: float = 9.0
const RING_COLOR: Color = Color(1.0, 0.86, 0.45, 0.9)

var _goods: int
var _state: int = -1

@onready var _body: Node3D = $Body
@onready var _ring: RangeRing = $Ring
@onready var _label: Label3D = $Label


func _ready() -> void:
	_body.scale = Vector3.ONE * ModelScale.DEPOSIT
	_body.position.y = -SINK * _body.scale.y
	SignScale.follow(self, [_label])
	_ring.show_range(RING_RADIUS, RING_COLOR)


func show_deposit(deposit: Deposit) -> void:
	_goods = deposit.goods
	if deposit.rock != Vector2.ZERO:
		# Le dos de la carrière touche la paroi.
		_body.rotation.y = atan2(-deposit.rock.x, -deposit.rock.y)
	show_state(WILD)


func show_state(state: int) -> void:
	if state == _state:
		return
	_state = state
	for model: Node in _body.get_children():
		model.queue_free()
	var scene: PackedScene = WILD_MODELS[_goods]
	if state != WILD:
		scene = OPENED_MODELS[_goods] if state == OPENED else WORKSITE_MODEL
	_body.add_child(FactionModels.create(scene))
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
