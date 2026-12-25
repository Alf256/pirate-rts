class_name SettlersNode
extends Node3D
## Jusqu'à quatre colons aux couleurs de leur civilisation, qui marchent, portent leur
## récolte et font ensemble le geste de leur tâche. `people.gdshader` bouge leurs
## membres et montre l'outil et la charge du moment.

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

## Un colon tombe en ce temps, et reste à terre jusqu'à `BURIAL_TIME`.
const FALL_TIME: float = 0.7
const BURIAL_TIME: float = 5.0

## Part de l'écart avec l'hôte rattrapée en une seconde.
const CATCH_UP: float = 5.0
const TURN_SPEED: float = 6.0
const STEPS_PER_SECOND: float = 3.0
## Décalage entre deux colons, pour qu'ils ne marchent pas au pas.
const PHASE_GAP: float = 1.7
## Vitesse à laquelle ils changent d'allure.
const EASE: float = 5.0
## Écart en dessous duquel ils sont considérés à l'arrêt.
const STILL: float = 0.02

## Des porteurs : ni lanterne ni ressource au-dessus d'eux. À régler avant de les ajouter.
var is_plain: bool = false

var _target: Vector3
var _goods := GoodsIcon.new(7.0, 3.3)
var _time: float = 0.0
var _is_working: bool = false
var _task: Task = Task.HAMMER
var _carried: int = Goods.NONE
var _work_yaw: float = 0.0
## Allures du modèle, de 0 à 1.
var _walk: float = 0.0
var _work: float = 0.0
var _meshes: Array[Node] = []
## Place de chacun dans le groupe en marche.
var _places: Array[Vector3] = []
## Colons debout : les suivants sont tombés.
var _count: int = 4

@onready var _figures: Node3D = $Figures


func _ready() -> void:
	add_child(_goods)
	_goods.hide()
	_figures.scale = Vector3.ONE * ModelScale.SETTLER
	if not is_plain:
		NightLamp.carry(_figures)
	SignScale.follow(self, [_goods])


func set_faction(faction: int) -> void:
	var model: Node3D = FactionModels.create(FactionModels.SETTLERS[faction])
	_figures.add_child(model)
	_meshes = model.find_children("*", "MeshInstance3D", true, false)
	for mesh: MeshInstance3D in _meshes:
		_places.append(mesh.position)


## Au port, ils sont à l'intérieur des bâtiments.
func show_state(place: Vector3, carried: int, is_home: bool) -> void:
	_target = place
	_goods.visible = carried != Goods.NONE and not is_plain
	_goods.show_goods(carried)
	_figures.visible = not is_home
	_is_working = false
	_carried = carried
	_set_all(&"carry", float(carried != Goods.NONE))
	_set_all(&"cargo", carried)


## Ils récoltent `goods`, ou bâtissent si c'est NONE, tournés vers leur ouvrage.
func show_work(place: Vector3, direction: Vector2, goods: int = Goods.NONE) -> void:
	_target = place
	_goods.hide()
	_figures.show()
	_is_working = true
	_work_yaw = MapSpace.to_yaw(direction.angle()) if direction != Vector2.ZERO else _figures.rotation.y
	_carried = Goods.NONE
	_task = TASKS.get(goods, Task.HAMMER)
	_set_all(&"task", _task)
	_set_all(&"carry", 0.0)


## Faux à l'intérieur des bâtiments.
func is_outside() -> bool:
	return _figures.visible


## Les premiers restent debout ; ceux qui manquent tombent sur place, ou reviennent.
## `at_once` : le groupe vient d'apparaître, personne ne tombe sous nos yeux.
func show_count(count: int, at_once: bool = false) -> void:
	for index: int in _meshes.size():
		var mesh: MeshInstance3D = _meshes[index]
		if index < count and index >= _count:
			mesh.top_level = false
			mesh.transform = Transform3D(Basis.IDENTITY, _places[index])
			mesh.show()
		elif index >= count and index < _count:
			if at_once:
				mesh.hide()
			else:
				_fall(mesh)
	_count = mini(count, _meshes.size())


func standing_count() -> int:
	return _count


## Il reste là où il est tombé, même si le groupe s'enfuit.
func _fall(mesh: MeshInstance3D) -> void:
	var place: Transform3D = mesh.global_transform
	mesh.top_level = true
	mesh.global_transform = place
	for parameter: StringName in [&"walk", &"work", &"carry"]:
		mesh.set_instance_shader_parameter(parameter, 0.0)
	var tween: Tween = mesh.create_tween()
	tween.tween_method(func(share: float) -> void:
		if mesh.top_level:
			mesh.global_transform = place.rotated_local(Vector3.BACK, share * share * PI / 2.0)
	, 0.0, 1.0, FALL_TIME)
	tween.tween_interval(BURIAL_TIME - FALL_TIME)
	tween.tween_callback(func() -> void: mesh.visible = not mesh.top_level)


func is_working() -> bool:
	return _is_working


## Geste en cours. N'a de sens que s'ils travaillent.
func task() -> Task:
	return _task


## Ressource sur leur dos, ou NONE.
func carried() -> int:
	return _carried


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
	for index: int in _count:
		var line := Vector3(0.0, 0.0, (index - (_meshes.size() - 1) * 0.5) * WORK_GAP)
		(_meshes[index] as MeshInstance3D).position = _places[index].lerp(line, _work)
		(_meshes[index] as MeshInstance3D).set_instance_shader_parameter(
			&"phase", _time * STEPS_PER_SECOND * PI + index * PHASE_GAP
		)


func _turn(yaw: float, delta: float) -> void:
	_figures.rotation.y = lerp_angle(_figures.rotation.y, yaw, minf(TURN_SPEED * delta, 1.0))


## `value` : un entier doit rester un entier, le shader ne le convertit pas.
func _set_all(parameter: StringName, value: Variant) -> void:
	for index: int in _count:
		(_meshes[index] as MeshInstance3D).set_instance_shader_parameter(parameter, value)
