class_name SettlersNode
extends Node3D
## Quatre colons qui marchent ensemble aux couleurs de leur civilisation.

## Part de l'écart avec l'hôte rattrapée en une seconde.
const CATCH_UP: float = 5.0
const TURN_SPEED: float = 6.0
const STEP_HEIGHT: float = 0.35
const STEPS_PER_SECOND: float = 3.0
## Écart en dessous duquel ils sont considérés à l'arrêt.
const STILL: float = 0.02

var _target: Vector3
var _goods := GoodsIcon.new(8.0, 5.0)
var _time: float = 0.0

@onready var _figures: Node3D = $Figures


func _ready() -> void:
	add_child(_goods)
	_goods.hide()
	_figures.scale = Vector3.ONE * ModelScale.SETTLER
	SignScale.follow(self, [_goods])


func set_faction(faction: int) -> void:
	var coat := StandardMaterial3D.new()
	coat.albedo_color = FactionColors.HULL[faction]
	coat.roughness = 1.0
	for figure: Node3D in _figures.get_children():
		(figure.get_node("Coat") as MeshInstance3D).material_override = coat


## Au port, ils sont à l'intérieur des bâtiments.
func show_state(place: Vector3, carried: int, is_home: bool) -> void:
	_target = place
	_goods.visible = carried != Goods.NONE
	_goods.show_goods(carried)
	_figures.visible = not is_home


func _process(delta: float) -> void:
	var gap: Vector3 = _target - position
	position += gap * minf(CATCH_UP * delta, 1.0)
	var direction := Vector2(gap.x, gap.z)
	var is_walking: bool = direction.length() > STILL
	if is_walking:
		_time += delta
		_figures.rotation.y = lerp_angle(
			_figures.rotation.y, MapSpace.to_yaw(direction.angle()), minf(TURN_SPEED * delta, 1.0)
		)
	for index: int in _figures.get_child_count():
		var step: float = absf(sin((_time * STEPS_PER_SECOND + index * 0.37) * PI))
		(_figures.get_child(index) as Node3D).position.y = step * STEP_HEIGHT if is_walking else 0.0
