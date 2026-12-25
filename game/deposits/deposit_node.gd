class_name DepositNode
extends Node3D
## Gisement posé sur une île : sauvage, puis en chantier, puis exploité. Un
## cercle fin l'entoure quand un port sélectionné peut l'exploiter.

enum { WILD, WORKSITE, OPENED }

const WILD_MODELS: Dictionary[int, PackedScene] = {
	Goods.FOOD: preload("res://assets/models/field_wild.glb"),
	Goods.STONE: preload("res://assets/v3/models/stone_wild.glb"),
	Goods.SPICES: preload("res://assets/models/plantation_wild.glb"),
	Goods.GOLD: preload("res://assets/v3/models/gold_wild.glb"),
	Goods.FURS: preload("res://assets/v3/models/furs_wild.glb"),
}
const OPENED_MODELS: Dictionary[int, PackedScene] = {
	Goods.FOOD: preload("res://assets/models/field.glb"),
	Goods.STONE: preload("res://assets/v3/models/stone_built.glb"),
	Goods.SPICES: preload("res://assets/models/plantation.glb"),
	Goods.GOLD: preload("res://assets/v3/models/gold_built.glb"),
	Goods.FURS: preload("res://assets/v3/models/furs_built.glb"),
}
const WORKSITE_MODEL: PackedScene = preload("res://assets/v3/models/worksite.glb")
## Enfonce le socle d'herbe des modèles : le vrai sol de l'île passe par-dessus. Un champ
## n'en a pas, il pousse dans ce sol.
const SINK: float = 0.12
## Où les colons travaillent dans chaque exploitation : au milieu du carré moissonné
## d'un champ, ou devant la roche, qui les cacherait.
const WORK_SPOTS: Dictionary[int, Vector2] = {
	Goods.FOOD: Vector2(2.4, 2.5),
	Goods.STONE: Vector2(5.4, 0.6),
	Goods.SPICES: Vector2(2.4, 2.8),
	Goods.GOLD: Vector2(3.4, 1.0),
	Goods.FURS: Vector2(1.5, 5.5),
}
## Ils font face à l'ouvrage, un peu de côté pour qu'on voie leur geste. Les
## chasseurs visent hors du camp.
const TO_WORK: Vector2 = Vector2(0.75, -0.66)
const TO_GAME: Vector2 = Vector2(1.0, 0.3)
## Au plus près du modèle, et assez fin pour ne pas prendre toute la place.
const RING_RADIUS: float = 7.8
const RING_WIDTH: float = 0.22
const RING_COLOR: Color = Color(1.0, 0.86, 0.45, 0.75)
## Pendant que le joueur choisit où bâtir, l'exploitation se devine dans un anneau vert
## qui bat.
const CHOICE_WIDTH: float = 0.7
const CHOICE_BEAT: float = 4.0
const CHOICE_SWELL: float = 0.05
const GHOST: float = 0.4

var _goods: int
var _state: int = -1
var _ghost: Node3D

@onready var _body: Node3D = $Body
@onready var _ring: RangeRing = $Ring


func _ready() -> void:
	_body.scale = Vector3.ONE * ModelScale.DEPOSIT
	_ring.show_range(RING_RADIUS, RING_COLOR, RING_WIDTH)
	set_process(false)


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
	var is_rooted: bool = _goods in Forest.FIELDS and state != WORKSITE
	_body.position.y = 0.0 if is_rooted else -SINK * _body.scale.y
	_body.add_child(FactionModels.create(scene))


## Poste de travail sur la carte, puis direction du regard.
func work_spot() -> PackedVector2Array:
	var turn: float = -_body.rotation.y
	var direction: Vector2 = TO_GAME if _goods == Goods.FURS else TO_WORK
	return [MapSpace.to_map(position) + WORK_SPOTS[_goods].rotated(turn), direction.rotated(turn)]


func state() -> int:
	return _state


func show_in_range(is_in_range: bool) -> void:
	_ring.visible = is_in_range


## Allume ce gisement parmi ceux où le joueur peut bâtir.
func show_choice(is_choice: bool) -> void:
	if is_choice == (_ghost != null):
		return
	_body.visible = not is_choice
	set_process(is_choice)
	if is_choice:
		_ring.show_range(RING_RADIUS, BuildingPlacement.FREE, CHOICE_WIDTH)
		_ghost = FactionModels.create(OPENED_MODELS[_goods])
		_ghost.transform = _body.transform
		for mesh: GeometryInstance3D in _ghost.find_children("*", "GeometryInstance3D", true, false):
			mesh.transparency = GHOST
		add_child(_ghost)
	else:
		_ring.show_range(RING_RADIUS, RING_COLOR, RING_WIDTH)
		_ring.scale = Vector3.ONE
		_ghost.queue_free()
		_ghost = null


func is_choice() -> bool:
	return _ghost != null


func _process(_delta: float) -> void:
	var beat: float = sin(Time.get_ticks_msec() / 1000.0 * CHOICE_BEAT)
	_ring.scale = Vector3.ONE * (1.0 + CHOICE_SWELL * beat)
