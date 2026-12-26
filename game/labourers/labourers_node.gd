class_name LabourersNode
extends Node3D
## Équipe de quatre ouvriers ou fermiers aux couleurs de leur civilisation, qui font
## ensemble le geste de leur tâche. `people.gdshader` bouge leurs membres et montre
## l'outil du moment.

## Gestes, dans l'ordre du shader.
enum Task { AXE, PICK, SCYTHE, BASKET, GUN, HAMMER }

## Geste de chaque ressource. Tout ce qui se bâtit se fait au marteau.
const TASKS: Dictionary[int, Task] = {
	Goods.WOOD: Task.AXE,
	Goods.STONE: Task.PICK,
	Goods.GOLD: Task.PICK,
	Goods.FOOD: Task.SCYTHE,
	Goods.SPICES: Task.BASKET,
	Goods.FURS: Task.GUN,
}
## Au travail, ils se mettent côte à côte pour ne pas se gêner, en unités du modèle.
const WORK_GAP: float = 2.0

## Part de l'écart avec l'hôte rattrapée en une seconde.
const CATCH_UP: float = 5.0
const TURN_SPEED: float = 6.0
const STEPS_PER_SECOND: float = 3.0
## Décalage entre deux d'entre eux, pour qu'ils ne marchent pas au pas.
const PHASE_GAP: float = 1.7
## Vitesse à laquelle ils changent d'allure.
const EASE: float = 5.0
## Écart en dessous duquel ils sont considérés à l'arrêt.
const STILL: float = 0.02

## À régler avant de les ajouter.
var has_lantern: bool = true

var _target: Vector3
var _time: float = 0.0
var _is_working: bool = false
var _task: Task = Task.HAMMER
var _work_yaw: float = 0.0
## Allures du modèle, de 0 à 1.
var _walk: float = 0.0
var _work: float = 0.0
var _meshes: Array[Node] = []
## Place de chacun dans le groupe en marche.
var _places: Array[Vector3] = []

@onready var _figures: Node3D = $Figures


func _ready() -> void:
	_figures.scale = Vector3.ONE * ModelScale.TOWNSFOLK
	if has_lantern:
		NightLamp.carry(_figures)


func set_faction(faction: int) -> void:
	var model: Node3D = FactionModels.create(FactionModels.LABOURERS[faction])
	_figures.add_child(model)
	_meshes = model.find_children("*", "MeshInstance3D", true, false)
	for mesh: MeshInstance3D in _meshes:
		_places.append(mesh.position)


## Ils attendent, sans outil.
func show_wait(place: Vector3) -> void:
	_target = place
	_is_working = false


## Ils récoltent `goods`, ou bâtissent si c'est NONE, tournés vers leur ouvrage.
func show_work(place: Vector3, direction: Vector2, goods: int = Goods.NONE) -> void:
	_target = place
	_is_working = true
	_work_yaw = MapSpace.to_yaw(direction.angle()) if direction != Vector2.ZERO else _figures.rotation.y
	_task = TASKS.get(goods, Task.HAMMER)
	_set_all(&"task", _task)


func is_working() -> bool:
	return _is_working


## Geste en cours. N'a de sens que s'ils travaillent.
func task() -> Task:
	return _task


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
	if _walk + _work == 0.0:
		return
	_time += delta
	_set_all(&"walk", _walk)
	_set_all(&"work", _work)
	for index: int in _meshes.size():
		var line := Vector3(0.0, 0.0, (index - (_meshes.size() - 1) * 0.5) * WORK_GAP)
		(_meshes[index] as MeshInstance3D).position = _places[index].lerp(line, _work)
		(_meshes[index] as MeshInstance3D).set_instance_shader_parameter(
			&"phase", _time * STEPS_PER_SECOND * PI + index * PHASE_GAP
		)


func _turn(yaw: float, delta: float) -> void:
	_figures.rotation.y = lerp_angle(_figures.rotation.y, yaw, minf(TURN_SPEED * delta, 1.0))


## `value` : un entier doit rester un entier, le shader ne le convertit pas.
func _set_all(parameter: StringName, value: Variant) -> void:
	for index: int in _meshes.size():
		(_meshes[index] as MeshInstance3D).set_instance_shader_parameter(parameter, value)
