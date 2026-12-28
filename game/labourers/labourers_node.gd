class_name LabourersNode
extends Node3D
## Équipe de quatre ouvriers ou fermiers aux couleurs de leur civilisation, qui font
## ensemble le geste de leur tâche. `people.gdshader`, ou `toon_limbs.gdshader` pour les ouistitis
## des Indigènes, bouge leurs membres et montre l'outil du moment.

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
## Combien ils sont dans le modèle.
const TEAM: int = 4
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
## Au crépuscule, ils rentrent à la file : leur allure, l'écart entre eux et la distance où
## leur rang se défait, en unités de carte.
const HOME_PACE: float = 1.3
const HOME_GAP: float = 0.8
const FILE_AFTER: float = 1.2
## Radians de la foulée par unité de carte.
const STRIDE: float = 10.3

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
## Ceux du modèle qui ne sont pas venus (`show_hands`).
var _absent: Array[Node] = []
## Place de chacun dans le groupe en marche.
var _places: Array[Vector3] = []
## Le chemin de chacun jusqu'à la maison, ou rien, et sa place au départ.
var _trips: Array[HomeTrip] = []
var _starts: Array[Vector3] = []
var _is_homeward: bool = false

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


## Combien d'entre eux sont là, de 0 à `TEAM`. Personne n'arrive ni ne part sur le chemin de la
## maison : ce sera pour le lendemain.
func show_hands(count: int) -> void:
	if count == _meshes.size() or is_away():
		return
	while _meshes.size() > count:
		_absent.push_front(_meshes.pop_back())
		(_absent[0] as MeshInstance3D).visible = false
	while _meshes.size() < count and not _absent.is_empty():
		_meshes.append(_absent.pop_front())
		(_meshes[-1] as MeshInstance3D).visible = true
	_set_all(&"task", _task)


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


## Tout de suite en rang devant leur ouvrage, sans s'y rendre.
func settle() -> void:
	for index: int in _meshes.size():
		(_meshes[index] as MeshInstance3D).position = _in_line(index)


## Ils posent leurs outils et rentrent par ces points de la scène. `is_late` : personne ne les a
## vus partir, ils sont déjà rentrés.
func go_home(way: Array[Vector3], is_late: bool) -> void:
	if _is_homeward or way.is_empty():
		return
	_is_homeward = true
	if _trips.is_empty():
		for index: int in _meshes.size():
			_trips.append(HomeTrip.along(way, index * HOME_GAP))
			_starts.append((_meshes[index] as MeshInstance3D).global_position - way[0])
	if is_late:
		for trip: HomeTrip in _trips:
			trip.finish()


## Ils connaissent déjà leur chemin : inutile de le chercher encore.
func is_homeward() -> bool:
	return _is_homeward


## À l'aurore, ils reviennent par le même chemin.
func come_back() -> void:
	_is_homeward = false


## Vrai s'ils ne sont pas tous à leur ouvrage.
func is_away() -> bool:
	return not _trips.is_empty()


func is_working() -> bool:
	return _is_working


## Geste en cours. N'a de sens que s'ils travaillent.
func task() -> Task:
	return _task


func _process(delta: float) -> void:
	if is_away():
		_travel(delta)
		return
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
		(_meshes[index] as MeshInstance3D).position = _places[index].lerp(_in_line(index), _work)
		(_meshes[index] as MeshInstance3D).set_instance_shader_parameter(
			&"phase", _time * STEPS_PER_SECOND * PI + index * PHASE_GAP
		)


func _travel(delta: float) -> void:
	_walk = 0.0
	_work = 0.0
	var is_back: bool = not _is_homeward
	for index: int in _meshes.size():
		var trip: HomeTrip = _trips[index]
		var figure: MeshInstance3D = _meshes[index]
		trip.advance(delta * HOME_PACE, _is_homeward)
		is_back = is_back and not trip.is_away()
		figure.visible = not trip.is_inside()
		figure.global_position = trip.place() + _starts[index] * (
			1.0 - smoothstep(0.0, FILE_AFTER, trip.travelled())
		)
		if trip.is_away():
			var way: Vector3 = trip.heading(_is_homeward)
			figure.global_rotation.y = lerp_angle(
				figure.global_rotation.y, atan2(-way.z, way.x),
				minf(HomeTrip.TURN_SPEED * delta, 1.0)
			)
		figure.set_instance_shader_parameter(&"walk", float(trip.is_away()))
		figure.set_instance_shader_parameter(&"work", 0.0)
		figure.set_instance_shader_parameter(&"phase", trip.travelled() * STRIDE)
	if not is_back:
		return
	_trips.clear()
	_starts.clear()
	_work = 1.0
	for figure: MeshInstance3D in _meshes:
		figure.rotation.y = 0.0


func _turn(yaw: float, delta: float) -> void:
	_figures.rotation.y = lerp_angle(_figures.rotation.y, yaw, minf(TURN_SPEED * delta, 1.0))


## Côte à côte, au travail.
func _in_line(index: int) -> Vector3:
	return Vector3(0.0, 0.0, (index - (_meshes.size() - 1) * 0.5) * WORK_GAP)


## `value` : un entier doit rester un entier, le shader ne le convertit pas.
func _set_all(parameter: StringName, value: Variant) -> void:
	for index: int in _meshes.size():
		(_meshes[index] as MeshInstance3D).set_instance_shader_parameter(parameter, value)
