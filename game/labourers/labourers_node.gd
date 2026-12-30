class_name LabourersNode
extends Node3D
## Équipe de quatre ouvriers ou fermiers aux couleurs de leur civilisation, qui font
## ensemble le geste de leur tâche. `people.gdshader`, ou `toon_limbs.gdshader` pour les ouistitis
## des Indigènes, bouge leurs membres et montre l'outil du moment.

## Gestes, dans l'ordre du shader.
enum Task { AXE, PICK, SCYTHE, BASKET, GUN, HAMMER }
## Geste réglé image par image par un `LabourHand` : `ACT` dans le shader.
const ACT: int = 30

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

## Raideur avec laquelle l'équipe suit l'hôte (`Glide`).
const PULL: float = 10.0
const TURN_SPEED: float = 6.0
const STEPS_PER_SECOND: float = 3.0
## Décalage entre deux d'entre eux, pour qu'ils ne marchent pas au pas.
const PHASE_GAP: float = 1.7
## Part de cadence qui distingue chacun des autres.
const OWN_BEAT: float = 0.08
## Vitesse à laquelle ils changent de geste, et se mettent en ligne.
const EASE: float = 4.0
const LINE_EASE: float = 1.4
## Au crépuscule, ils rentrent à la file : leur allure, l'écart entre eux et la distance où
## leur rang se défait, en unités de carte.
const HOME_PACE: float = 1.3
const HOME_GAP: float = 0.8
const FILE_AFTER: float = 1.2

## À régler avant de les ajouter.
var has_lantern: bool = true

var _target: Vector3
var _time: float = 0.0
var _is_working: bool = false
var _task: Task = Task.HAMMER
## Geste montré : il ne change que les bras baissés.
var _shown_task: Task = Task.HAMMER
var _work_yaw: float = 0.0
## Part du geste, de 0 à 1.
var _work: float = 0.0
## De leur rang en marche, 0, à leur ligne au travail, 1.
var _line: float = 0.0
var _glide: Glide
var _strollers: Dictionary[Node, Stroller] = {}
var _is_idle: bool = false
var _meshes: Array[Node] = []
## Ceux du modèle qui ne sont pas venus (`show_hands`).
var _absent: Array[Node] = []
## Place de chacun dans le groupe en marche.
var _places: Array[Vector3] = []
## Le chemin de chacun jusqu'à la maison, ou rien, et sa place au départ.
var _trips: Array[HomeTrip] = []
var _starts: Array[Vector3] = []
var _is_homeward: bool = false
## Dans un champ ou un camp de trappeurs, chacun a sa tâche.
var _hands: Array[LabourHand] = []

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
		_strollers[mesh] = Stroller.new(mesh, 1.0, _strollers.size() * PHASE_GAP)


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
	if not _is_roaming():
		_set_all(&"task", _shown_task)
	_is_idle = false


## Ils vivent dans ce champ, chacun à sa tâche. `first` : le rang du premier d'entre eux parmi
## tous ceux du champ. À dire une fois, après `set_faction`.
func live_in(field: FieldWork, first: int) -> void:
	_is_working = true
	_task = Task.SCYTHE
	for figure: MeshInstance3D in _meshes:
		_hands.append(FieldHand.create(figure, _strollers[figure], field, first + _hands.size()))


## Ils vivent dans ce camp de trappeurs. À dire une fois, après `set_faction`.
func hunt_from(camp: TrapperCamp) -> void:
	_is_working = true
	_task = Task.GUN
	for figure: MeshInstance3D in _meshes:
		_hands.append(Trapper.create(figure, _strollers[figure], camp, _hands.size()))


## Chacun a sa tâche, au lieu de travailler en ligne.
func _is_roaming() -> bool:
	return not _hands.is_empty()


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
	_show_task()


## Tout de suite en rang devant leur ouvrage, sans s'y rendre.
func settle() -> void:
	_line = 1.0
	if _is_roaming():
		_roam(0.0)
		return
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
			var own: Array[Vector3] = way
			if _is_roaming():
				own = _hands[index].way_home(way)
				_work = 1.0
			_trips.append(HomeTrip.along(own, 0.0 if _is_roaming() else index * HOME_GAP))
			_starts.append((_meshes[index] as MeshInstance3D).global_position - own[0])
			_strollers[_meshes[index]].start_here()
	if is_late:
		for index: int in _trips.size():
			_trips[index].finish()
			_strollers[_meshes[index]].forget()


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


## Avancement du geste du `index`-ième d'une équipe : chacun a sa cadence.
static func beat(time: float, index: int) -> float:
	var own: float = 1.0 + OWN_BEAT * sin(index * 2.4)
	return time * own * STEPS_PER_SECOND * PI + index * PHASE_GAP


func _process(delta: float) -> void:
	_time += delta
	# Posée là par quelqu'un d'autre : elle n'y a pas marché.
	if _glide == null or position != _glide.place:
		_glide = Glide.new(position, _figures.rotation.y, PULL)
	if is_away():
		_travel(delta)
		return
	if _is_roaming():
		_roam(delta)
		return
	if _is_idle and not _is_working and position.is_equal_approx(_target):
		return
	var yaw: float = _work_yaw if _is_working else _glide.yaw
	if _glide.is_moving:
		yaw = MapSpace.to_yaw(MapSpace.to_map(_glide.velocity).angle())
	_glide.follow(_target, yaw, delta)
	var is_ready: bool = _is_working and not _glide.is_moving
	_work = move_toward(_work, float(is_ready and _shown_task == _task), EASE * delta)
	_show_task()
	_line = move_toward(_line, float(is_ready), LINE_EASE * delta)
	var before: Array[Vector3] = []
	for figure: MeshInstance3D in _meshes:
		before.append(figure.global_position)
	position = _glide.place
	_figures.rotation.y = _glide.yaw
	_set_all(&"work", smoothstep(0.0, 1.0, _work))
	_is_idle = _work + _line == 0.0
	for index: int in _meshes.size():
		var figure: MeshInstance3D = _meshes[index]
		figure.position = _places[index].lerp(_in_line(index), smoothstep(0.0, 1.0, _line))
		# De retour de la maison, il se tourne vers son ouvrage.
		figure.rotation.y = lerp_angle(figure.rotation.y, 0.0, minf(TURN_SPEED * delta, 1.0))
		figure.set_instance_shader_parameter(&"phase", beat(_time, index))
		var gait: Gait = _strollers[figure].gait
		gait.advance(before[index].distance_to(figure.global_position), delta)
		gait.show_on(figure)
		_is_idle = _is_idle and gait.walk == 0.0


func _roam(delta: float) -> void:
	for index: int in _meshes.size():
		_hands[index].advance(delta)


func _show_task() -> void:
	if _work == 0.0:
		_shown_task = _task
		_set_all(&"task", _task)


func _travel(delta: float) -> void:
	_work = move_toward(_work, 0.0, EASE * delta)
	_set_all(&"work", smoothstep(0.0, 1.0, _work))
	_is_idle = false
	var is_back: bool = not _is_homeward
	for index: int in _meshes.size():
		var trip: HomeTrip = _trips[index]
		var figure: MeshInstance3D = _meshes[index]
		var stroller: Stroller = _strollers[figure]
		trip.advance(delta * HOME_PACE, _is_homeward)
		figure.visible = not stroller.is_home(trip)
		if not figure.visible:
			stroller.forget()
			is_back = false
			continue
		var place: Vector3 = trip.place() + _starts[index] * (
			1.0 - smoothstep(0.0, FILE_AFTER, trip.travelled())
		)
		var yaw: float = figure.global_rotation.y
		if trip.is_away():
			var way: Vector3 = trip.heading(_is_homeward)
			yaw = atan2(-way.z, way.x)
		stroller.go(place, yaw, delta, true)
		is_back = is_back and not trip.is_away() and stroller.is_at(place)
	if is_back:
		_trips.clear()
		_starts.clear()


## Côte à côte, au travail.
func _in_line(index: int) -> Vector3:
	return Vector3(0.0, 0.0, (index - (_meshes.size() - 1) * 0.5) * WORK_GAP)


## `value` : un entier doit rester un entier, le shader ne le convertit pas.
func _set_all(parameter: StringName, value: Variant) -> void:
	for index: int in _meshes.size():
		(_meshes[index] as MeshInstance3D).set_instance_shader_parameter(parameter, value)
