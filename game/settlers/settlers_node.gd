class_name SettlersNode
extends Node3D
## Quatre colons aux couleurs de leur civilisation, qui marchent, portent leur
## récolte et travaillent ensemble. `people.gdshader` bouge leurs bras et leurs jambes.

## Part de l'écart avec l'hôte rattrapée en une seconde.
const CATCH_UP: float = 5.0
const TURN_SPEED: float = 6.0
const STEPS_PER_SECOND: float = 3.0
## Décalage entre deux colons, pour qu'ils ne marchent pas au pas.
const PHASE_GAP: float = 1.7
## Vitesse à laquelle ils changent d'allure.
const EASE: float = 5.0
const FIGURES_PER_MODEL: int = 4
## Entre deux rangs, à l'échelle du modèle.
const ROW_GAP: float = 3.2
## Écart en dessous duquel ils sont considérés à l'arrêt.
const STILL: float = 0.02

var _target: Vector3
var _goods := GoodsIcon.new(8.0, 5.0)
var _time: float = 0.0
var _is_working: bool = false
var _work_yaw: float = 0.0
## Allures du modèle, de 0 à 1.
var _walk: float = 0.0
var _work: float = 0.0
var _meshes: Array[Node] = []

@onready var _figures: Node3D = $Figures


func _ready() -> void:
	add_child(_goods)
	_goods.hide()
	_figures.scale = Vector3.ONE * ModelScale.SETTLER
	SignScale.follow(self, [_goods])


## Un modèle montre quatre personnages : au-delà, un autre rang se place derrière.
func set_faction(faction: int, count: int = FIGURES_PER_MODEL) -> void:
	for row: int in ceili(float(count) / FIGURES_PER_MODEL):
		var model: Node3D = FactionModels.create(FactionModels.SETTLERS[faction])
		model.position.x = -ROW_GAP * row
		_figures.add_child(model)
		_meshes.append_array(model.find_children("*", "MeshInstance3D", true, false))
	show_count(count)


func show_count(count: int) -> void:
	for index: int in _meshes.size():
		(_meshes[index] as MeshInstance3D).visible = index < count


## Au port, ils sont à l'intérieur des bâtiments.
func show_state(place: Vector3, carried: int, is_home: bool) -> void:
	_target = place
	_goods.visible = carried != Goods.NONE
	_goods.show_goods(carried)
	_figures.visible = not is_home
	_is_working = false
	_set_all(&"carry", float(carried != Goods.NONE))


## Ils récoltent, abattent ou bâtissent, tournés vers leur ouvrage.
func show_work(place: Vector3, direction: Vector2) -> void:
	_target = place
	_goods.hide()
	_figures.show()
	_is_working = true
	_work_yaw = MapSpace.to_yaw(direction.angle()) if direction != Vector2.ZERO else _figures.rotation.y
	_set_all(&"carry", 0.0)


## Faux à l'intérieur des bâtiments.
func is_outside() -> bool:
	return _figures.visible


func is_working() -> bool:
	return _is_working


func _process(delta: float) -> void:
	var gap: Vector3 = _target - position
	position += gap * minf(CATCH_UP * delta, 1.0)
	var direction := Vector2(gap.x, gap.z)
	var is_walking: bool = direction.length() > STILL
	if is_walking:
		_turn(MapSpace.to_yaw(direction.angle()), delta)
	elif _is_working:
		_turn(_work_yaw, delta)
	_walk = move_toward(_walk, float(is_walking), EASE * delta)
	_work = move_toward(_work, float(_is_working and not is_walking), EASE * delta)
	if not _figures.visible or _walk + _work == 0.0:
		return
	_time += delta
	_set_all(&"walk", _walk)
	_set_all(&"work", _work)
	for index: int in _meshes.size():
		(_meshes[index] as MeshInstance3D).set_instance_shader_parameter(
			&"phase", _time * STEPS_PER_SECOND * PI + index * PHASE_GAP
		)


func _turn(yaw: float, delta: float) -> void:
	_figures.rotation.y = lerp_angle(_figures.rotation.y, yaw, minf(TURN_SPEED * delta, 1.0))


func _set_all(parameter: StringName, value: float) -> void:
	for mesh: MeshInstance3D in _meshes:
		mesh.set_instance_shader_parameter(parameter, value)
