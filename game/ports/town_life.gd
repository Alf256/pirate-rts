class_name TownLife
extends Node3D
## Vie d'un port et de ses bâtiments : fumée des cheminées, habitants et figurants, posés sur
## les repères de chaque modèle (`tools/models`) : `stand_<rôle>` reste à sa place, `night_<rôle>`
## ne sort que la nuit, `walk_<rôle>_<chemin>` va et vient et `round_<rôle>_<tournée>` travaille à
## un poste puis au suivant. `pen_hen` borde le terrain des poules. C'est un décor : on ne
## sélectionne pas ces gens. Au crépuscule, ouvriers et habitants rentrent par les chemins de
## `WaysHome`. Les machines tournent aussi : `turn` et `saw` à la scierie, `vane` au moulin à vent.

## Gestes des figurants, dans l'ordre de `people.gdshader`, après ceux des ouvriers.
enum Task {
	SAW = 6, POUND, WEAVE, STIR, STACK, COUNT, ROLL, SWEEP, TOAST, FIDDLE, DANCE, PRAY,
}

## Va et vient sur son chemin, chargé à l'aller.
class Walker:
	extends RefCounted
	var figure: MeshInstance3D
	var stroller: Stroller
	var yaw: float = 0.0
	var stops: Array[Vector3] = []
	var length: float = 0.0
	var is_docker: bool = false
	## Avance sur les autres porteurs du même modèle, en secondes.
	var head_start: float = 0.0
	## Son horloge s'arrête quand il est chez lui.
	var clock: float = 0.0
	## Son chemin jusqu'à chez lui, ou null, et s'il part du bout de son va-et-vient.
	var trip: HomeTrip
	var is_from_end: bool = false
	var work: float = 0.0


## Travaille à chaque poste, puis marche au suivant, et revient par le même chemin.
class Rounder:
	extends RefCounted
	var figure: MeshInstance3D
	## Part du geste de son métier.
	var work: float = 0.0
	var stroller: Stroller
	var posts: Array[Transform3D] = []
	var head_start: float = 0.0
	var clock: float = 0.0
	## Du premier poste jusqu'à chez lui, ou null.
	var trip: HomeTrip


## Reste à sa place, tourné comme son repère.
class Stander:
	extends RefCounted
	var figure: MeshInstance3D
	var stroller: Stroller
	var role: StringName
	var place: Vector3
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
## Chemin fait avant de prendre sa charge.
const PICKED_UP: float = 0.25
## Arrêt à chaque bout du chemin, en secondes.
const REST: float = 2.5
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
## Ils rentrent l'un après l'autre, en unités de carte.
const LAG: float = 0.5
## Celui qui n'a pas de chemin s'efface dans le noir.
const DARK: float = 0.95
const HEN: StringName = &"hen"
const GUARD: StringName = &"guard"
## Roue de la scierie, en radians par seconde, et course de ses lames.
const WHEEL: PackedScene = preload("res://assets/models/sawmill_wheel.glb")
const WATER_WHEEL: PackedScene = preload("res://assets/models/water_wheel.glb")
const BLADES: PackedScene = preload("res://assets/models/sawmill_blades.glb")
const WHEEL_PACE: float = 0.9
const BLADES_PACE: float = 7.0
const BLADES_REACH: float = 0.17
## Roue d'une scie à eau : son rayon à chaque niveau, et ses radians par seconde.
const WATER_WHEEL_SIZES: Array[float] = [0.8, 0.88, 0.96, 1.05, 1.15]
const WATER_WHEEL_PACE: float = 1.1
## Ailes d'un moulin à vent, en radians par seconde. Elles ralentissent le soir, en secondes.
const VANES: PackedScene = preload("res://assets/models/farm_mill_sails.glb")
const PIRATE_VANES: PackedScene = preload("res://assets/models/farm_mill_sails_pirate.glb")
## Taille des ailes à chaque niveau du moulin.
const VANES_SIZES: Array[float] = [0.65, 0.74, 0.83, 0.92, 1.0]
const VANES_PACE: float = 0.7
const VANES_STOP: float = 6.0

var _time: float = 0.0
## Échelle du modèle : ses habitants gardent leur taille.
var _scale: float = 1.0
var _walkers: Array[Walker] = []
var _rounders: Array[Rounder] = []
var _flock: HenFlock
var _standers: Array[Stander] = []
var _is_stopped: bool = false
## Les gens de la taverne et les gardes restent dehors la nuit.
var _goes_home: bool = false
## Faux tant que personne ne les regarde.
var _is_settled: bool = false
## Une roue et des lames, ou rien.
var _wheels: Array[Node3D] = []
var _blades: Dictionary[Node3D, float] = {}
var _water_wheel: Node3D
var _vanes: Node3D
var _vanes_pace: float = VANES_PACE


## Peuple `model`, affiché à l'échelle `model_scale`. `home` : le modèle sur lequel il est posé, dont
## les portes accueillent aussi ses gens.
static func animate(
	model: Node3D, faction: int, model_scale: float, home: PackedScene = null
) -> TownLife:
	var life := TownLife.new()
	life._scale = model_scale
	life._flock = HenFlock.new(model_scale)
	model.add_child(life)
	var cast: Node3D = _cast_of(faction)
	var routes: Dictionary[String, Walker] = {}
	var title: String = model.scene_file_path if home == null else home.resource_path
	var ways: Dictionary = WaysHome.TOWN.get(title.get_file().get_basename(), {})
	life._goes_home = not ways.is_empty()
	var rounds: Dictionary[String, Rounder] = {}
	for mark: Node in model.find_children("*_*", "Node3D", true, false):
		var words: PackedStringArray = mark.name.split("_")
		var place: Transform3D = within(model, mark as Node3D)
		match words[0]:
			"smoke":
				life._add_smoke(place.origin)
			"turn", "saw":
				life._add_machine(model, words[0] == "turn", place)
			"water":
				life._add_water_wheel(model, place, int(words[1]))
			"vane":
				life._add_vanes(model, faction, place, int(words[1]))
			"stand", "night":
				var stander: Stander = life._add_stander(
					cast.get_node(words[1]), place, words[0] == "night"
				)
				if stander != null:
					stander.trip = life._trip_home(model, ways, _key_of(mark, mark.name))
			"walk":
				var route: String = words[1] + words[2]
				if not routes.has(route):
					routes[route] = life._add_walker(cast.get_node(words[1]))
					var key: String = _key_of(mark, "walk_%s_%s" % [words[1], words[2]])
					routes[route].trip = life._trip_home(model, ways, key)
					routes[route].is_from_end = ways.has(key) and ways[key][0]
				routes[route].stops.append(place.origin)
			"round":
				var tour: String = words[1] + words[2]
				if not rounds.has(tour):
					rounds[tour] = life._add_rounder(cast.get_node(words[1]))
					rounds[tour].trip = life._trip_home(
						model, ways, _key_of(mark, "round_%s_%s" % [words[1], words[2]])
					)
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
static func within(model: Node3D, mark: Node3D) -> Transform3D:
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
			place = within(model, part as Node3D) * place
		points.append(place)
	return HomeTrip.along(points, get_child_count() % 5 * LAG / _scale)


## Un atelier arrêté se vide, et ne fume plus.
func show_stopped(is_stopped: bool) -> void:
	_is_stopped = is_stopped


## Un figurant de chaque rôle, sous son nom.
static func _cast_of(faction: int) -> Node3D:
	var cast := Node3D.new()
	for scene: PackedScene in [
		FactionModels.RESIDENTS[FactionLook.of(faction)],
		FactionModels.WORKERS[FactionLook.of(faction)],
	]:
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
	if _water_wheel != null:
		_water_wheel.rotate_object_local(Vector3.RIGHT, WATER_WHEEL_PACE * delta)
	if _vanes != null:
		_vanes_pace = move_toward(
			_vanes_pace, 0.0 if DayLight.is_rest else VANES_PACE, VANES_PACE / VANES_STOP * delta
		)
		_vanes.rotate_object_local(Vector3.BACK, -_vanes_pace * delta)
	for blades: Node3D in _blades:
		blades.position.y = _blades[blades] + sin(_time * BLADES_PACE) * BLADES_REACH
	for walker: Walker in _walkers:
		if not _head_home(walker, delta):
			walker.clock += delta
			_walk(walker, delta)
	for rounder: Rounder in _rounders:
		if not _leave_round(rounder, delta):
			rounder.clock += delta
			_go_round(rounder, delta)
	_flock.move(delta, _passers())
	var moment: float = _time
	for stander: Stander in _standers:
		if stander.trip == null or not _travel(stander.trip, stander.stroller, delta):
			_stand(stander, moment, delta)
		moment += PHASE_GAP


## Personne ne regardait : chacun est déjà là où l'heure le veut.
func _settle() -> void:
	_is_settled = true
	_vanes_pace = 0.0 if DayLight.is_rest else VANES_PACE
	for walker: Walker in _walkers:
		if walker.trip != null and DayLight.is_rest:
			walker.clock = _departure(walker)
		_settle_trip(walker.trip)
		walker.stroller.forget()
	for rounder: Rounder in _rounders:
		if rounder.trip != null and DayLight.is_rest:
			rounder.clock = -rounder.head_start
		_settle_trip(rounder.trip)
		rounder.stroller.forget()
	for stander: Stander in _standers:
		_settle_trip(stander.trip)
		stander.stroller.forget()


static func _settle_trip(trip: HomeTrip) -> void:
	if trip == null:
		return
	if DayLight.is_rest:
		trip.finish()
	else:
		trip.advance(INF, false)


## Moment de son va-et-vient où il arrive au bout d'où part le chemin de sa maison.
func _departure(walker: Walker) -> float:
	var trip: float = walker.length / PACE * _scale
	return (trip if walker.is_from_end else 2.0 * trip + REST) - walker.head_start


## Sans chemin jusqu'à chez lui, il s'efface dans le noir. Un garde fait sa ronde toute la nuit.
func _stays_out(role: StringName) -> bool:
	return not _goes_home or role == GUARD or DayLight.lamps < DARK


## Vrai s'il est en route ou chez lui. La nuit, il finit d'abord son trajet.
func _head_home(walker: Walker, delta: float) -> bool:
	if walker.trip == null:
		walker.figure.visible = _stays_out(StringName(walker.figure.name.rstrip("0123456789")))
		return false
	var lap: float = 2.0 * (walker.length / PACE * _scale + REST)
	var since: float = fposmod(walker.clock - _departure(walker), lap)
	if not walker.trip.is_away() and (not DayLight.is_rest or since > REST):
		return false
	return _travel(walker.trip, walker.stroller, delta)


## Comme `_head_home`, pour qui fait une tournée : il rentre depuis son premier poste.
func _leave_round(rounder: Rounder, delta: float) -> bool:
	if rounder.trip == null:
		rounder.figure.visible = _stays_out(StringName(rounder.figure.name.rstrip("0123456789")))
		return false
	if not rounder.trip.is_away():
		var moment: float = fposmod(rounder.clock + rounder.head_start, _tour_of(rounder))
		if not DayLight.is_rest or moment > SHIFT:
			return false
	return _travel(rounder.trip, rounder.stroller, delta)


## Fait un pas vers la maison, ou en revient. Faux s'il est à sa place.
func _travel(trip: HomeTrip, stroller: Stroller, delta: float) -> bool:
	var is_homeward: bool = DayLight.is_rest
	trip.advance(delta * PACE / _scale, is_homeward)
	stroller.figure.visible = not stroller.is_home(trip)
	if not trip.is_away():
		return false
	if not stroller.figure.visible:
		stroller.forget()
		return true
	var way: Vector3 = trip.heading(is_homeward)
	stroller.go(trip.place(), atan2(-way.z, way.x), delta)
	stroller.act(0.0, 0.0, delta)
	return true


func _walk(walker: Walker, delta: float) -> void:
	var pace: float = PACE / _scale
	var trip: float = walker.length / pace
	var moment: float = fposmod(walker.clock + walker.head_start, 2.0 * (trip + REST))
	var is_back: bool = moment >= trip + REST
	var travelled: float = minf(fmod(moment, trip + REST), trip) * pace
	var is_moving: bool = travelled < walker.length
	var from_start: float = walker.length - travelled if is_back else travelled
	for index: int in walker.stops.size() - 1:
		var from: Vector3 = walker.stops[index]
		var to: Vector3 = walker.stops[index + 1]
		var span: float = from.distance_to(to)
		if from_start <= span or index == walker.stops.size() - 2:
			var way: Vector3 = from - to if is_back else to - from
			if is_moving or walker.yaw == 0.0:
				walker.yaw = atan2(-way.z, way.x)
			walker.stroller.go(from.lerp(to, minf(from_start / span, 1.0)), walker.yaw, delta)
			break
		from_start -= span
	if walker.is_docker and not is_moving:
		var share: float = (moment - trip - (trip + REST if is_back else 0.0)) / REST
		_handle_load(walker.stroller, share, is_back, delta)
		return
	# Il prend sa charge une fois en route et la lâche à l'arrivée : elle ne tourne pas avec lui
	# contre un mur.
	var is_loaded: bool = not is_back and (walker.is_docker or (
		is_moving and travelled * _scale > PICKED_UP
	))
	walker.stroller.act(0.0 if walker.is_docker else walker.work, float(is_loaded), delta)
	if not walker.is_docker:
		walker.figure.set_instance_shader_parameter(&"phase", walker.clock * WORK_PACE)


## `share` : avancement de l'arrêt, de 0 à 1. La charge descend au sol ou en remonte, puis il
## se redresse.
func _handle_load(stroller: Stroller, share: float, is_lifting: bool, delta: float) -> void:
	var lifted: float = clampf(share * 1.25 - 0.25 if is_lifting else 1.0 - share * 1.25, 0.0, 1.0)
	stroller.figure.set_instance_shader_parameter(&"phase", LIFT_END * lifted * TAU / STACK_RATE)
	# Il entre dans le geste et en sort sans à-coup.
	var work: float = smoothstep(0.0, 0.15, share) - smoothstep(0.85, 1.0, share)
	stroller.act_as(work, float(lifted > 0.12), delta)


## Durée d'une tournée, aller et retour.
func _tour_of(rounder: Rounder) -> float:
	var tour: float = 0.0
	for index: int in rounder.posts.size() - 1:
		tour += 2.0 * (SHIFT + rounder.posts[index].origin.distance_to(
			rounder.posts[index + 1].origin
		) * _scale / PACE)
	return tour


func _go_round(rounder: Rounder, delta: float) -> void:
	var pace: float = PACE / _scale
	var last: int = rounder.posts.size() - 1
	var moment: float = fposmod(rounder.clock + rounder.head_start, _tour_of(rounder))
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
		rounder.stroller.go(from.origin.lerp(to.origin, share), yaw, delta)
		# Il finit son pas avant de se mettre à l'ouvrage.
		var is_ready: bool = not is_moving and rounder.stroller.gait.walk < 0.2
		rounder.stroller.act(rounder.work if is_ready else 0.0, 0.0, delta)
		rounder.figure.set_instance_shader_parameter(&"phase", rounder.clock * WORK_PACE)
		return


## Où sont ceux qui se déplacent, pour que les poules s'en écartent.
func _passers() -> Array[Vector2]:
	var places: Array[Vector2] = []
	for walker: Walker in _walkers:
		places.append(Vector2(walker.figure.position.x, walker.figure.position.z))
	for rounder: Rounder in _rounders:
		places.append(Vector2(rounder.figure.position.x, rounder.figure.position.z))
	return places


func _stand(stander: Stander, moment: float, delta: float) -> void:
	var figure: MeshInstance3D = stander.figure
	var yaw: float = stander.yaw
	figure.visible = not stander.is_nocturnal or DayLight.lamps > 0.0
	if stander.trip == null and _goes_home and not _is_outdoors(stander):
		figure.visible = DayLight.lamps < DARK
	if stander.role == GUARD:
		yaw += sin(moment * 0.35) * 1.3
	elif RECRUITS.has(stander.role):
		_drill(figure, RECRUITS[stander.role])
	elif TRADES.get(stander.role) == Task.DANCE:
		# Il danse sur place : le pas suit la musique, pas le chemin.
		figure.rotation.y = yaw + _time * SPIN
		figure.set_instance_shader_parameter(&"phase", _time * DANCE_PACE)
		figure.set_instance_shader_parameter(&"stride", _time * DANCE_PACE)
		return
	else:
		yaw += sin(moment * 0.5) * 0.12
		figure.set_instance_shader_parameter(&"phase", moment * WORK_PACE)
	if stander.trip == null:
		figure.rotation.y = yaw
		return
	# Rentré du chemin de sa maison, il reprend sa place et son geste.
	stander.stroller.go(stander.place, yaw, delta)
	stander.stroller.act(stander.work, stander.carry, delta)


static func _is_outdoors(stander: Stander) -> bool:
	return stander.is_nocturnal or stander.role == GUARD or RECRUITS.has(stander.role)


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


func _add_water_wheel(model: Node3D, place: Transform3D, level: int) -> void:
	_water_wheel = FactionModels.create(WATER_WHEEL)
	_water_wheel.transform = place.scaled_local(Vector3.ONE * WATER_WHEEL_SIZES[level - 1])
	model.add_child(_water_wheel)


func _add_vanes(model: Node3D, faction: int, place: Transform3D, level: int) -> void:
	_vanes = FactionModels.create(PIRATE_VANES if faction == Faction.PIRATE else VANES)
	_vanes.transform = place.scaled_local(Vector3.ONE * VANES_SIZES[level - 1])
	model.add_child(_vanes)


func _add_smoke(place: Vector3) -> void:
	var smoke: CPUParticles3D = SMOKE.instantiate()
	smoke.position = place
	add_child(smoke)


func _add_stander(source: Node, place: Transform3D, is_nocturnal: bool) -> Stander:
	if source.name == HEN:
		var hen: MeshInstance3D = _add_figure(source)
		hen.position = place.origin
		hen.rotation.y = place.basis.get_euler().y
		_flock.add_hen(hen)
		return null
	var stander := Stander.new()
	stander.figure = _add_figure(source)
	stander.figure.position = place.origin
	stander.figure.rotation.y = place.basis.get_euler().y
	stander.role = source.name
	stander.stroller = Stroller.new(stander.figure, _scale)
	stander.place = place.origin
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
	walker.stroller = Stroller.new(walker.figure, _scale)
	walker.work = 1.0 if TRADES.has(source.name) else WORK.get(StringName(source.name), 0.0)
	walker.is_docker = source.name == DOCKER
	if walker.is_docker:
		walker.figure.set_instance_shader_parameter(&"task", Task.STACK)
	_walkers.append(walker)
	return walker


func _add_rounder(source: Node) -> Rounder:
	var rounder := Rounder.new()
	rounder.figure = _add_figure(source)
	rounder.stroller = Stroller.new(rounder.figure, _scale)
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
