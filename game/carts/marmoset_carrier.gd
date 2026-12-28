class_name MarmosetCarrier
extends Carrier
## Un ouistiti qui porte une cargaison sur son dos, dans un sac d'où dépasse ce qu'il porte.

const COLORS: Dictionary[int, Color] = {
	Goods.WOOD: Color("a0673a"), Goods.STONE: Color("b9b6a6"), Goods.FOOD: Color("ffa927"),
	Goods.FURS: Color("8a5a3c"), Goods.GOLD: Color("ffd23e"), Goods.SPICES: Color("d9432b"),
	Goods.INDIGO: Color("3f4fb8"),
}
## Tout ce qui se fabrique.
const OTHER: Color = Color("e8d3a0")
## Part de l'écart avec l'hôte rattrapée en une seconde.
const CATCH_UP: float = 5.0
const STILL: float = 0.02
const TURN_SPEED: float = 8.0
const EASE: float = 6.0
## Radians de la foulée par unité de carte : ses pattes sont courtes.
const STRIDE: float = 9.0

var _ground: Callable = func(_place: Vector2) -> float: return 0.0
var _target: Vector2
var _place: Vector2
var _is_placed: bool = false
var _carried: int = Goods.NONE
var _walk: float = 0.0
var _walked: float = 0.0
var _figure: MeshInstance3D


func setup(ground: Callable) -> void:
	_ground = ground


func set_faction(faction: int) -> void:
	var crew: Node3D = FactionModels.create(FactionModels.LABOURERS[faction])
	_figure = crew.find_children("*", "MeshInstance3D", true, false)[0]
	_figure.owner = null
	_figure.get_parent().remove_child(_figure)
	crew.free()
	_figure.position = Vector3.ZERO
	_figure.scale = Vector3.ONE * ModelScale.TOWNSFOLK
	add_child(_figure)


func show_state(place: Vector3, goods: int, is_home: bool) -> void:
	_target = MapSpace.to_map(place)
	if not _is_placed or _target.distance_to(_place) > JUMP or (is_home and not visible):
		_place = _target
		_is_placed = true
		_stand()
	visible = not is_home
	_carried = goods
	_figure.set_instance_shader_parameter(&"carry", float(goods != Goods.NONE))
	_figure.set_instance_shader_parameter(&"load_color", COLORS.get(goods, OTHER))


func carried() -> int:
	return _carried


func bodies() -> Array[Node3D]:
	return [_figure]


func _process(delta: float) -> void:
	if not _is_placed or not visible:
		return
	var gap: Vector2 = _target - _place
	var step: Vector2 = gap * minf(CATCH_UP * delta, 1.0)
	_place += step
	_walked += step.length()
	var is_walking: bool = gap.length() > STILL
	_walk = move_toward(_walk, float(is_walking), EASE * delta)
	if is_walking:
		_figure.rotation.y = lerp_angle(
			_figure.rotation.y, MapSpace.to_yaw(gap.angle()), minf(TURN_SPEED * delta, 1.0)
		)
	_stand()


func _stand() -> void:
	position = MapSpace.to_scene(_place) + Vector3.UP * maxf(_ground.call(_place) as float, 0.0)
	_figure.set_instance_shader_parameter(&"walk", _walk)
	_figure.set_instance_shader_parameter(&"phase", _walked * STRIDE)
