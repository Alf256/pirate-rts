class_name TownLife
extends Node3D
## Vie d'un port et de ses bâtiments : fumée des cheminées, habitants et figurants, posés sur
## les repères de chaque modèle (`tools/models`) : `stand_<rôle>` reste à sa place, `night_<rôle>`
## ne sort que la nuit et `walk_<rôle>_<chemin>` va et vient. C'est un décor : on ne sélectionne
## pas ces gens. Au crépuscule, ouvriers et habitants rentrent par les chemins de `WaysHome`.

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
	## Avance sur les autres porteurs du même modèle, en secondes.
	var head_start: float = 0.0
	## Son horloge s'arrête quand il est chez lui.
	var clock: float = 0.0
	## Son chemin jusqu'à chez lui, ou null, et s'il part du bout de son va-et-vient.
	var trip: HomeTrip
	var is_from_end: bool = false
	var work: float = 0.0


## Reste à sa place, tourné comme son repère.
class Stander:
	extends RefCounted
	var figure: MeshInstance3D
	var role: StringName
	var yaw: float = 0.0
	var is_nocturnal: bool = false
	## Son chemin jusqu'à chez lui, ou null.
	var trip: HomeTrip
	## Ce qu'il fait de ses mains quand il est à sa place.
	var work: float = 0.0
	var carry: float = 0.0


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
## Ils rentrent l'un après l'autre, en unités de carte.
const LAG: float = 0.5
## Celui qui n'a pas de chemin s'efface dans le noir.
const DARK: float = 0.95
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
var _standers: Array[Stander] = []
var _is_stopped: bool = false
## Les gens de la taverne et les gardes restent dehors la nuit.
var _goes_home: bool = false
## Faux tant que personne ne les regarde.
var _is_settled: bool = false
## Une roue et des lames, ou rien.
var _wheels: Array[Node3D] = []
var _blades: Dictionary[Node3D, float] = {}


## Peuple `model`, affiché à l'échelle `model_scale`.
static func animate(model: Node3D, faction: int, model_scale: float) -> TownLife:
	var life := TownLife.new()
	life._scale = model_scale
	model.add_child(life)
	var cast: Node3D = _cast_of(faction)
	var routes: Dictionary[String, Walker] = {}
	var ways: Dictionary = WaysHome.TOWN.get(model.scene_file_path.get_file().get_basename(), {})
	life._goes_home = not ways.is_empty()
	for mark: Node in model.find_children("*_*", "Node3D", true, false):
		var words: PackedStringArray = mark.name.split("_")
		var place: Transform3D = _within(model, mark as Node3D)
		match words[0]:
			"smoke":
				life._add_smoke(place.origin)
			"turn", "saw":
				life._add_machine(model, words[0] == "turn", place)
			"stand", "night":
				var stander: Stander = life._add_stander(
					cast.get_node(words[1]), place, words[0] == "night"
				)
				stander.trip = life._trip_home(model, ways, _key_of(mark, mark.name))
			"walk":
				var route: String = words[1] + words[2]
				if not routes.has(route):
					routes[route] = life._add_walker(cast.get_node(words[1]))
					var key: String = _key_of(mark, "walk_%s_%s" % [words[1], words[2]])
					routes[route].trip = life._trip_home(model, ways, key)
					routes[route].is_from_end = ways.has(key) and ways[key][0]
				routes[route].stops.append(place.origin)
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


## Repère dans `WaysHome.TOWN` : le tronçon d'une aile de port, puis son nom.
static func _key_of(mark: Node, title: String) -> String:
	var holder: String = mark.get_parent().name
	return "%s/%s" % [holder if holder.begins_with("body_") else "", title]


func _trip_home(model: Node3D, ways: Dictionary, key: String) -> HomeTrip:
	if not ways.has(key):
		return null
	var points: Array[Vector3] = []
	for point: Array in ways[key][1]:
		var place: Vector3 = point[1]
		if point[0] != "":
			var part: Node = model.find_child(point[0], true, false)
			if part == null:
				return null
			place = _within(model, part as Node3D) * place
		points.append(place)
	return HomeTrip.along(points, get_child_count() % 5 * LAG / _scale)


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
		_is_settled = false
		return
	if not _is_settled:
		_settle()
	_time += delta
	for wheel: Node3D in _wheels:
		wheel.rotate_object_local(Vector3.BACK, -WHEEL_PACE * delta)
	for blades: Node3D in _blades:
		blades.position.y = _blades[blades] + sin(_time * BLADES_PACE) * BLADES_REACH
	for walker: Walker in _walkers:
		if not _head_home(walker, delta):
			walker.clock += delta
			walker.figure.set_instance_shader_parameter(&"work", walker.work)
			_walk(walker, delta)
	var moment: float = _time
	for stander: Stander in _standers:
		if stander.trip == null or not _travel(stander.trip, stander.figure, delta):
			_stand(stander, moment)
			stander.figure.set_instance_shader_parameter(&"work", stander.work)
			stander.figure.set_instance_shader_parameter(&"carry", stander.carry)
		moment += PHASE_GAP


## Personne ne regardait : chacun est déjà là où l'heure le veut.
func _settle() -> void:
	_is_settled = true
	for walker: Walker in _walkers:
		if walker.trip != null and DayLight.is_rest:
			walker.clock = _departure(walker)
			walker.trip.finish()
		elif walker.trip != null:
			walker.trip.advance(INF, false)
	for stander: Stander in _standers:
		if stander.trip != null and DayLight.is_rest:
			stander.trip.finish()
		elif stander.trip != null:
			stander.trip.advance(INF, false)


## Moment de son va-et-vient où il arrive au bout d'où part le chemin de sa maison.
func _departure(walker: Walker) -> float:
	var trip: float = walker.length / PACE * _scale
	return (trip if walker.is_from_end else 2.0 * trip + REST) - walker.head_start


## Vrai s'il est en route ou chez lui. La nuit, il finit d'abord son trajet.
func _head_home(walker: Walker, delta: float) -> bool:
	if walker.trip == null:
		walker.figure.visible = not _goes_home or DayLight.lamps < DARK
		return false
	var lap: float = 2.0 * (walker.length / PACE * _scale + REST)
	var since: float = fposmod(walker.clock - _departure(walker), lap)
	if not walker.trip.is_away() and (not DayLight.is_rest or since > REST):
		return false
	return _travel(walker.trip, walker.figure, delta)


## Fait un pas vers la maison, ou en revient. Faux s'il est à sa place.
func _travel(trip: HomeTrip, figure: MeshInstance3D, delta: float) -> bool:
	var is_homeward: bool = DayLight.is_rest
	trip.advance(delta * PACE / _scale, is_homeward)
	figure.visible = not trip.is_inside()
	if not trip.is_away():
		figure.set_instance_shader_parameter(&"walk", 0.0)
		return false
	figure.position = trip.place()
	var way: Vector3 = trip.heading(is_homeward)
	figure.rotation.y = lerp_angle(
		figure.rotation.y, atan2(-way.z, way.x), minf(HomeTrip.TURN_SPEED * delta, 1.0)
	)
	figure.set_instance_shader_parameter(&"walk", 1.0)
	figure.set_instance_shader_parameter(&"work", 0.0)
	figure.set_instance_shader_parameter(&"carry", 0.0)
	figure.set_instance_shader_parameter(&"phase", trip.travelled() * _scale * STRIDE)
	return true


func _walk(walker: Walker, delta: float) -> void:
	var pace: float = PACE / _scale
	var trip: float = walker.length / pace
	var moment: float = fposmod(walker.clock + walker.head_start, 2.0 * (trip + REST))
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
	figure.set_instance_shader_parameter(&"carry", float(not is_back))
	figure.set_instance_shader_parameter(&"phase", travelled * _scale * STRIDE)


func _stand(stander: Stander, moment: float) -> void:
	var figure: MeshInstance3D = stander.figure
	var yaw: float = stander.yaw
	figure.visible = not stander.is_nocturnal or DayLight.lamps > 0.0
	if stander.trip == null and _goes_home and not _is_outdoors(stander):
		figure.visible = DayLight.lamps < DARK
	if stander.role == HEN:
		# Elle picore, puis relève la tête et se tourne.
		var pecking: float = maxf(sin(moment * 0.9), 0.0) * (0.5 + 0.5 * sin(moment * 9.0))
		figure.rotation = Vector3(0.0, yaw + sin(floorf(moment * 0.45) * 2.4) * 1.2, -0.75 * pecking)
	elif stander.role == GUARD:
		figure.rotation.y = yaw + sin(moment * 0.35) * 1.3
	elif RECRUITS.has(stander.role):
		_drill(figure, RECRUITS[stander.role])
	elif TRADES.get(stander.role) == Task.DANCE:
		figure.rotation.y = yaw + _time * SPIN
		figure.set_instance_shader_parameter(&"phase", _time * DANCE_PACE)
	else:
		figure.rotation.y = yaw + sin(moment * 0.5) * 0.12
		figure.set_instance_shader_parameter(&"phase", moment * WORK_PACE)


static func _is_outdoors(stander: Stander) -> bool:
	return stander.is_nocturnal or stander.role in [HEN, GUARD] or RECRUITS.has(stander.role)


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


func _add_stander(source: Node, place: Transform3D, is_nocturnal: bool) -> Stander:
	var stander := Stander.new()
	stander.figure = _add_figure(source)
	stander.figure.position = place.origin
	stander.figure.rotation.y = place.basis.get_euler().y
	stander.role = source.name
	stander.yaw = stander.figure.rotation.y
	stander.is_nocturnal = is_nocturnal
	var trade: Task = TRADES.get(stander.role, Task.SAW)
	var is_trade: bool = TRADES.has(stander.role)
	stander.work = 1.0 if is_trade else WORK.get(stander.role, 0.0)
	stander.carry = float(is_trade and trade in LADEN)
	_standers.append(stander)
	return stander


func _add_walker(source: Node) -> Walker:
	var walker := Walker.new()
	walker.figure = _add_figure(source)
	walker.head_start = _walkers.size() * 7.3
	walker.work = 1.0 if TRADES.has(source.name) else WORK.get(StringName(source.name), 0.0)
	_walkers.append(walker)
	return walker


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
