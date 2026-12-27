class_name TownLife
extends Node3D
## Vie d'un port et de ses bâtiments : fumée des cheminées, habitants et figurants, posés sur
## les repères de chaque modèle (`tools/models`) : `stand_<rôle>` reste à sa place, `night_<rôle>`
## ne sort que la nuit, `walk_<rôle>_<chemin>` va et vient et `round_<rôle>_<tournée>` travaille à
## un poste puis au suivant. `pen_hen` borde le terrain des poules. C'est un décor : on ne
## sélectionne pas ces gens.

## Gestes des figurants, dans l'ordre de `people.gdshader`, après ceux des ouvriers.
enum Task {
	SAW = 6, POUND, WEAVE, STIR, STACK, COUNT, ROLL, SWEEP, TOAST, FIDDLE, DANCE, PRAY,
}

## Va et vient sur son chemin, chargé à l'aller.
class Walker:
	extends RefCounted
	var figure: MeshInstance3D
	var stops: Array[Vector3] = []
	var length: float = 0.0
	var is_docker: bool = false
	## Avance sur les autres porteurs du même modèle, en secondes.
	var head_start: float = 0.0


## Travaille à chaque poste, puis marche au suivant, et revient par le même chemin.
class Rounder:
	extends RefCounted
	var figure: MeshInstance3D
	## Part du geste de son métier.
	var work: float = 0.0
	var posts: Array[Transform3D] = []
	var head_start: float = 0.0


## Reste à sa place, tourné comme son repère.
class Stander:
	extends RefCounted
	var figure: MeshInstance3D
	var role: StringName
	var yaw: float = 0.0
	var is_nocturnal: bool = false


const SMOKE: PackedScene = preload("res://game/ports/chimney_smoke.tscn")
## Zoom au-delà duquel tout cela serait trop petit pour être vu.
const FARTHEST_ZOOM: float = 80.0
## Unités de carte par seconde.
const PACE: float = 0.65
## Radians de la foulée par unité de carte parcourue.
const STRIDE: float = 10.3
## Arrêt à chaque bout du chemin, en secondes.
const REST: float = 2.5
const TURN_SPEED: float = 7.0
## Travail à chaque poste d'une tournée, en secondes.
const SHIFT: float = 6.0
## Le porteur pose sa charge au bout de l'aller, et en prend une au départ. Dans le geste
## `Task.STACK`, la charge est en haut à mi-tour ; un tour prend `1 / STACK_RATE` doubles pas.
const DOCKER: StringName = &"docker"
const LIFT_END: float = 0.5
const STACK_RATE: float = 0.12
## Décalage entre deux habitants, en secondes, pour qu'ils ne bougent pas ensemble.
const PHASE_GAP: float = 2.3
## Part du geste de travail de chaque rôle.
const WORK: Dictionary[StringName, float] = {
	&"merchant": 0.22, &"gardener": 0.8, &"carpenter": 0.9, &"fisher": 0.06,
}
const WORK_PACE: float = 5.0
## Rôles des figurants des bâtiments, un geste chacun.
const TRADES: Dictionary[StringName, Task] = {
	&"sawyer": Task.SAW, &"pounder": Task.POUND, &"weaver": Task.WEAVE,
	&"tanner": Task.WEAVE, &"stirrer": Task.STIR,
	&"stacker": Task.STACK, &"clerk": Task.COUNT, &"cooper": Task.ROLL, &"sweeper": Task.SWEEP,
	&"drinker": Task.TOAST, &"tippler": Task.TOAST, &"fiddler": Task.FIDDLE,
	&"dancer": Task.DANCE, &"reveller": Task.DANCE, &"friar": Task.PRAY,
}
## Ceux qui tiennent quelque chose à deux mains, ou une chope pleine.
const LADEN: Array[Task] = [Task.POUND, Task.STIR, Task.STACK, Task.TOAST]
## Tours d'un danseur, en radians par seconde, et ses pas.
const SPIN: float = 1.3
const DANCE_PACE: float = 8.0
## Soldats à l'exercice, et leur arme.
const RECRUITS: Dictionary[StringName, int] = {
	&"musketeer": SoldiersWeapon.MUSKET, &"pikeman": SoldiersWeapon.PIKE,
}
## Position des soldats dans `soldiers.gdshader`, pour chaque arme.
const STANCES: Dictionary[int, int] = {SoldiersWeapon.MUSKET: 0, SoldiersWeapon.PIKE: 3}
## Exercice, en secondes : l'arme se lève, puis revient à l'épaule. Entre les deux, la pique
## frappe deux fois.
const DRILL: float = 9.0
const RAISED: float = 1.5
const LOWERED: float = 6.0
const THRUSTS: Array[float] = [2.8, 4.4]
const HEN: StringName = &"hen"
const GUARD: StringName = &"guard"
## Roue de la scierie, en radians par seconde, et course de ses lames.
const WHEEL: PackedScene = preload("res://assets/models/sawmill_wheel.glb")
const BLADES: PackedScene = preload("res://assets/models/sawmill_blades.glb")
const WHEEL_PACE: float = 0.9
const BLADES_PACE: float = 7.0
const BLADES_REACH: float = 0.17

var _time: float = 0.0
## Échelle du modèle : ses habitants gardent leur taille.
var _scale: float = 1.0
var _walkers: Array[Walker] = []
var _rounders: Array[Rounder] = []
var _flock: HenFlock
var _standers: Array[Stander] = []
var _is_stopped: bool = false
## Une roue et des lames, ou rien.
var _wheels: Array[Node3D] = []
var _blades: Dictionary[Node3D, float] = {}


## Peuple `model`, affiché à l'échelle `model_scale`.
static func animate(model: Node3D, faction: int, model_scale: float) -> TownLife:
	var life := TownLife.new()
	life._scale = model_scale
	life._flock = HenFlock.new(model_scale)
	model.add_child(life)
	var cast: Node3D = _cast_of(faction)
	var routes: Dictionary[String, Walker] = {}
	var rounds: Dictionary[String, Rounder] = {}
	for mark: Node in model.find_children("*_*", "Node3D", true, false):
		var words: PackedStringArray = mark.name.split("_")
		var place: Transform3D = _within(model, mark as Node3D)
		match words[0]:
			"smoke":
				life._add_smoke(place.origin)
			"turn", "saw":
				life._add_machine(model, words[0] == "turn", place)
			"stand", "night":
				life._add_stander(cast.get_node(words[1]), place, words[0] == "night")
			"walk":
				var route: String = words[1] + words[2]
				if not routes.has(route):
					routes[route] = life._add_walker(cast.get_node(words[1]))
				routes[route].stops.append(place.origin)
			"round":
				var tour: String = words[1] + words[2]
				if not rounds.has(tour):
					rounds[tour] = life._add_rounder(cast.get_node(words[1]))
				rounds[tour].posts.append(place)
			"pen":
				life._flock.add_corner(place.origin)
	for walker: Walker in life._walkers:
		for index: int in walker.stops.size() - 1:
			walker.length += walker.stops[index].distance_to(walker.stops[index + 1])
	cast.free()
	life._process(0.0)
	return life


## Place de ce repère dans le modèle : une aile du port le range avec les murs d'un tronçon.
static func _within(model: Node3D, mark: Node3D) -> Transform3D:
	var place: Transform3D = mark.transform
	var holder: Node = mark.get_parent()
	while holder != model:
		place = (holder as Node3D).transform * place
		holder = holder.get_parent()
	return place


## Un atelier arrêté se vide, et ne fume plus.
func show_stopped(is_stopped: bool) -> void:
	_is_stopped = is_stopped


## Un figurant de chaque rôle, sous son nom.
static func _cast_of(faction: int) -> Node3D:
	var cast := Node3D.new()
	for scene: PackedScene in [FactionModels.RESIDENTS[faction], FactionModels.WORKERS[faction]]:
		var model: Node3D = FactionModels.create(scene)
		for figure: Node in model.find_children("*", "MeshInstance3D", true, false):
			figure.owner = null
			figure.reparent(cast, false)
		model.free()
	for role: StringName in RECRUITS:
		var squad: Node3D = FactionModels.create(
			FactionModels.soldiers_scene(faction, RECRUITS[role])
		)
		var recruit: Node = squad.find_children("*", "MeshInstance3D", true, false)[0]
		recruit.owner = null
		recruit.reparent(cast, false)
		recruit.name = role
		squad.free()
	return cast


func _process(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	visible = not _is_stopped and (camera == null or camera.size < FARTHEST_ZOOM)
	if not visible:
		return
	_time += delta
	for wheel: Node3D in _wheels:
		wheel.rotate_object_local(Vector3.BACK, -WHEEL_PACE * delta)
	for blades: Node3D in _blades:
		blades.position.y = _blades[blades] + sin(_time * BLADES_PACE) * BLADES_REACH
	for walker: Walker in _walkers:
		_walk(walker, delta)
	for rounder: Rounder in _rounders:
		_go_round(rounder, delta)
	_flock.move(delta, _passers())
	var moment: float = _time
	for stander: Stander in _standers:
		_stand(stander, moment)
		moment += PHASE_GAP


func _walk(walker: Walker, delta: float) -> void:
	var pace: float = PACE / _scale
	var trip: float = walker.length / pace
	var moment: float = fmod(_time + walker.head_start, 2.0 * (trip + REST))
	var is_back: bool = moment >= trip + REST
	var travelled: float = minf(fmod(moment, trip + REST), trip) * pace
	var is_moving: bool = travelled < walker.length
	var from_start: float = walker.length - travelled if is_back else travelled
	var figure: MeshInstance3D = walker.figure
	for index: int in walker.stops.size() - 1:
		var from: Vector3 = walker.stops[index]
		var to: Vector3 = walker.stops[index + 1]
		var span: float = from.distance_to(to)
		if from_start <= span or index == walker.stops.size() - 2:
			figure.position = from.lerp(to, minf(from_start / span, 1.0))
			var way: Vector3 = from - to if is_back else to - from
			if is_moving:
				var yaw: float = atan2(-way.z, way.x)
				figure.rotation.y = lerp_angle(figure.rotation.y, yaw, minf(TURN_SPEED * delta, 1.0))
			break
		from_start -= span
	figure.set_instance_shader_parameter(&"walk", float(is_moving))
	if walker.is_docker and not is_moving:
		_handle_load(figure, (moment - trip - (trip + REST if is_back else 0.0)) / REST, is_back)
		return
	figure.set_instance_shader_parameter(&"carry", float(not is_back))
	figure.set_instance_shader_parameter(&"phase", travelled * _scale * STRIDE)
	if walker.is_docker:
		figure.set_instance_shader_parameter(&"work", 0.0)


## `share` : avancement de l'arrêt, de 0 à 1. La charge descend au sol ou en remonte, puis il
## se redresse.
func _handle_load(figure: MeshInstance3D, share: float, is_lifting: bool) -> void:
	var lifted: float = clampf(share * 1.25 - 0.25 if is_lifting else 1.0 - share * 1.25, 0.0, 1.0)
	figure.set_instance_shader_parameter(&"carry", float(lifted > 0.12))
	figure.set_instance_shader_parameter(&"phase", LIFT_END * lifted * TAU / STACK_RATE)
	# Il entre dans le geste et en sort sans à-coup.
	figure.set_instance_shader_parameter(
		&"work", smoothstep(0.0, 0.15, share) - smoothstep(0.85, 1.0, share)
	)


func _go_round(rounder: Rounder, delta: float) -> void:
	var pace: float = PACE / _scale
	var last: int = rounder.posts.size() - 1
	var tour: float = 0.0
	for index: int in last:
		tour += 2.0 * (SHIFT + rounder.posts[index].origin.distance_to(rounder.posts[index + 1].origin) / pace)
	var moment: float = fmod(_time + rounder.head_start, tour)
	var figure: MeshInstance3D = rounder.figure
	for leg: int in 2 * last:
		var from: Transform3D = rounder.posts[leg if leg <= last else 2 * last - leg]
		var to: Transform3D = rounder.posts[leg + 1 if leg < last else 2 * last - leg - 1]
		var walk: float = from.origin.distance_to(to.origin) / pace
		if moment >= SHIFT + walk:
			moment -= SHIFT + walk
			continue
		var is_moving: bool = moment > SHIFT
		var share: float = maxf(moment - SHIFT, 0.0) / walk
		var way: Vector3 = to.origin - from.origin
		var yaw: float = atan2(-way.z, way.x) if is_moving else from.basis.get_euler().y
		figure.position = from.origin.lerp(to.origin, share)
		figure.rotation.y = lerp_angle(figure.rotation.y, yaw, minf(TURN_SPEED * delta, 1.0))
		figure.set_instance_shader_parameter(&"walk", float(is_moving))
		figure.set_instance_shader_parameter(&"work", 0.0 if is_moving else rounder.work)
		figure.set_instance_shader_parameter(
			&"phase", share * walk * PACE * STRIDE if is_moving else moment * WORK_PACE
		)
		return


## Où sont ceux qui se déplacent, pour que les poules s'en écartent.
func _passers() -> Array[Vector2]:
	var places: Array[Vector2] = []
	for walker: Walker in _walkers:
		places.append(Vector2(walker.figure.position.x, walker.figure.position.z))
	for rounder: Rounder in _rounders:
		places.append(Vector2(rounder.figure.position.x, rounder.figure.position.z))
	return places


func _stand(stander: Stander, moment: float) -> void:
	var figure: MeshInstance3D = stander.figure
	var yaw: float = stander.yaw
	figure.visible = not stander.is_nocturnal or DayLight.lamps > 0.0
	if stander.role == GUARD:
		figure.rotation.y = yaw + sin(moment * 0.35) * 1.3
	elif RECRUITS.has(stander.role):
		_drill(figure, RECRUITS[stander.role])
	elif TRADES.get(stander.role) == Task.DANCE:
		figure.rotation.y = yaw + _time * SPIN
		figure.set_instance_shader_parameter(&"phase", _time * DANCE_PACE)
	else:
		figure.rotation.y = yaw + sin(moment * 0.5) * 0.12
		figure.set_instance_shader_parameter(&"phase", moment * WORK_PACE)


## Tous ensemble, au même commandement.
func _drill(figure: MeshInstance3D, weapon: int) -> void:
	var moment: float = fmod(_time, DRILL)
	var aim: float = (
		smoothstep(RAISED, RAISED + 0.7, moment) - smoothstep(LOWERED, LOWERED + 0.9, moment)
	)
	figure.set_instance_shader_parameter(&"aim", aim)
	if weapon == SoldiersWeapon.PIKE:
		var thrust: float = 0.0
		for blow: float in THRUSTS:
			thrust += smoothstep(blow, blow + 0.15, moment) - smoothstep(blow + 0.35, blow + 0.9, moment)
		figure.set_instance_shader_parameter(&"strike", thrust)


## Elle reste en place quand l'atelier s'arrête : elle appartient au bâtiment.
func _add_machine(model: Node3D, is_wheel: bool, place: Transform3D) -> void:
	var machine: Node3D = FactionModels.create(WHEEL if is_wheel else BLADES)
	machine.transform = place
	model.add_child(machine)
	if is_wheel:
		_wheels.append(machine)
	else:
		_blades[machine] = place.origin.y


func _add_smoke(place: Vector3) -> void:
	var smoke: CPUParticles3D = SMOKE.instantiate()
	smoke.position = place
	add_child(smoke)


func _add_stander(source: Node, place: Transform3D, is_nocturnal: bool) -> void:
	if source.name == HEN:
		var hen: MeshInstance3D = _add_figure(source)
		hen.position = place.origin
		hen.rotation.y = place.basis.get_euler().y
		_flock.add_hen(hen)
		return
	var stander := Stander.new()
	stander.figure = _add_figure(source)
	stander.figure.position = place.origin
	stander.figure.rotation.y = place.basis.get_euler().y
	stander.role = source.name
	stander.yaw = stander.figure.rotation.y
	stander.is_nocturnal = is_nocturnal
	_standers.append(stander)


func _add_walker(source: Node) -> Walker:
	var walker := Walker.new()
	walker.figure = _add_figure(source)
	walker.head_start = _walkers.size() * 7.3
	walker.is_docker = source.name == DOCKER
	if walker.is_docker:
		walker.figure.set_instance_shader_parameter(&"task", Task.STACK)
	_walkers.append(walker)
	return walker


func _add_rounder(source: Node) -> Rounder:
	var rounder := Rounder.new()
	rounder.figure = _add_figure(source)
	rounder.work = WORK.get(StringName(source.name), 0.0)
	rounder.head_start = _rounders.size() * 7.3
	_rounders.append(rounder)
	return rounder


func _add_figure(source: Node) -> MeshInstance3D:
	var role: StringName = source.name
	var figure: MeshInstance3D = source.duplicate()
	var is_recruit: bool = RECRUITS.has(role)
	figure.scale = Vector3.ONE * (ModelScale.SOLDIER if is_recruit else ModelScale.TOWNSFOLK) / _scale
	add_child(figure, true)
	if is_recruit:
		figure.set_instance_shader_parameter(&"stance", STANCES[RECRUITS[role]])
		figure.set_instance_shader_parameter(&"rhythm", get_child_count() * PHASE_GAP)
	elif TRADES.has(role):
		figure.set_instance_shader_parameter(&"task", TRADES[role])
		figure.set_instance_shader_parameter(&"work", 1.0)
		figure.set_instance_shader_parameter(&"carry", float(TRADES[role] in LADEN))
		figure.set_instance_shader_parameter(&"walk", float(TRADES[role] == Task.DANCE))
	else:
		figure.set_instance_shader_parameter(&"work", WORK.get(role, 0.0))
	return figure
