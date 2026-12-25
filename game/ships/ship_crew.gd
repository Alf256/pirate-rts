class_name ShipCrew
extends Node3D
## Équipage d'un navire : chaque marin marche sur le pont, travaille à un poste quelques
## secondes, puis en change. Du décor, sans effet sur les règles. `sailors.gdshader`
## bouge leurs membres ; trois dessins suffisent à tout l'équipage.

## Ce que fait le navire, donc ce que font ses marins.
enum Duty { SAILING, RESTING, STORM, FIGHT }
## Gestes, dans l'ordre du shader.
enum Task { HELM, HAUL, SCRUB, LOOKOUT, RAM, BUCKET, SACK, FURL, TALK }

const LOOKS: int = 3
const CREW: Dictionary[int, int] = {
	ShipType.FRIGATE: 15,
	ShipType.GALLEON: 13,
	ShipType.BRIG: 10,
}
## Hauteur d'un marin dans son modèle.
const MODEL_HEIGHT: float = 2.9
## Pas par seconde, en tailles de marin, et allure au combat ou sous la tempête.
const WALK_SPEED: float = 0.85
const HURRY: float = 1.9
const STEP_RATE: float = 9.4
const TURN_SPEED: float = 7.0
const EASE: float = 5.0
## Durée d'une tâche, en secondes, et d'un quart à la barre.
const TASK_TIME: Vector2 = Vector2(3.5, 8.0)
const HELM_TIME: float = 25.0
## Un nouveau service interrompt la tâche en cours dans ce délai.
const REACTION_TIME: float = 1.2
## Les gestes reprennent à l'identique après ce temps : le shader garde un petit nombre.
const PHASE_LOOP: float = 8.0 * PI
## Vigie : balayage de l'horizon, en radians.
const SCAN: float = 0.6
## Vue trop haute pour voir un marin bouger.
const FAR_VIEW: float = 95.0

const SHARES: Dictionary[Duty, Dictionary] = {
	Duty.SAILING: {Task.HAUL: 0.4, Task.SCRUB: 0.22, Task.LOOKOUT: 0.12, Task.BUCKET: 0.14, Task.SACK: 0.12},
	Duty.RESTING: {Task.SACK: 0.38, Task.SCRUB: 0.22, Task.TALK: 0.22, Task.BUCKET: 0.12, Task.LOOKOUT: 0.06},
	Duty.STORM: {Task.HAUL: 0.8, Task.BUCKET: 0.2},
	Duty.FIGHT: {Task.BUCKET: 0.6, Task.HAUL: 0.4},
}


class Sailor:
	extends RefCounted
	var place: Vector3
	var yaw: float = 0.0
	## Point du pont où il est, ou celui qu'il va atteindre.
	var point: int = -1
	var path: PackedVector3Array = []
	var task: Task = Task.TALK
	var station: ShipDeck.Station
	## Moitié de vergue d'un gabier, ou -1.
	var yard: int = -1
	var left: float = 0.0
	var walk: float = 0.0
	var work: float = 0.0
	var phase: float = randf() * PHASE_LOOP


var _deck: ShipDeck
var _duty: Duty = Duty.SAILING
var _is_larboard: bool = true
var _sailors: Array[Sailor] = []
var _drawings: Array[MultiMesh] = []
var _time: float = 0.0


## `model` : navire à l'échelle de la carte, qui les porte et les balance avec lui.
static func board(model: Node3D, type: int, faction: int) -> ShipCrew:
	var crew := ShipCrew.new()
	crew.name = "Crew"
	crew._deck = ShipDeck.of(model)
	(model.find_child("deck", true, false) as Node3D).hide()
	crew._enlist(CREW[type], faction)
	model.add_child(crew)
	return crew


func show_duty(duty: Duty, is_larboard: bool = _is_larboard) -> void:
	if duty == _duty and (duty != Duty.FIGHT or is_larboard == _is_larboard):
		return
	_duty = duty
	_is_larboard = is_larboard
	for sailor: Sailor in _sailors:
		if sailor.yard < 0 and (sailor.task != Task.HELM or duty == Duty.RESTING):
			sailor.left = minf(sailor.left, randf() * REACTION_TIME)


func duty() -> Duty:
	return _duty


## Vrai si les canons servis sont ceux de bâbord. N'a de sens qu'au combat.
func is_larboard() -> bool:
	return _is_larboard


func sailors() -> Array[Sailor]:
	return _sailors


func _enlist(count: int, faction: int) -> void:
	for place: int in _deck.crew_places(count):
		var sailor := Sailor.new()
		sailor.point = place
		sailor.place = _deck.position_of(place)
		sailor.yaw = randf() * TAU
		_sailors.append(sailor)
	for yard: int in _deck.yards.size():
		var topman := Sailor.new()
		topman.yard = yard
		topman.place = _deck.yards[yard][0].lerp(_deck.yards[yard][1], randf())
		topman.task = Task.FURL
		_sailors.append(topman)
	var model: Node = FactionModels.SAILORS[faction].instantiate()
	for look: int in LOOKS:
		var drawing := MultiMesh.new()
		drawing.transform_format = MultiMesh.TRANSFORM_3D
		drawing.use_custom_data = true
		drawing.mesh = (model.find_child("sailor_%d" % look, true, false) as MeshInstance3D).mesh
		drawing.instance_count = ceili((_sailors.size() - look) / float(LOOKS))
		_drawings.append(drawing)
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = drawing
		instance.material_override = FactionModels.MATERIALS["sailors"]
		add_child(instance)
	model.free()
	for index: int in _sailors.size():
		_draw(index)


func _process(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null and camera.size > FAR_VIEW:
		return
	advance(delta)


func advance(delta: float) -> void:
	_time += delta
	for index: int in _sailors.size():
		var sailor: Sailor = _sailors[index]
		if sailor.yard >= 0:
			_move_along_yard(sailor, delta)
		else:
			_live(sailor, delta)
		_draw(index)


func _live(sailor: Sailor, delta: float) -> void:
	var is_walking: bool = not sailor.path.is_empty()
	# Un sac ou un seau se porte en marchant ; le reste se fait sur place.
	var is_carrying: bool = sailor.task == Task.SACK or sailor.task == Task.BUCKET
	if is_walking:
		_walk_on(sailor, delta)
	else:
		sailor.left -= delta
		var aim: float = sailor.yaw if sailor.station == null else sailor.station.yaw
		if sailor.task == Task.LOOKOUT:
			aim += sin(_time * 0.7) * SCAN
		sailor.yaw = lerp_angle(sailor.yaw, aim, minf(TURN_SPEED * delta, 1.0))
		if sailor.left <= 0.0:
			_choose(sailor)
	sailor.walk = move_toward(sailor.walk, float(is_walking), EASE * delta)
	sailor.work = move_toward(sailor.work, float(is_carrying or not is_walking), EASE * delta)
	sailor.phase = fmod(sailor.phase + STEP_RATE * _pace() * delta, PHASE_LOOP)


func _pace() -> float:
	return HURRY if _duty == Duty.FIGHT or _duty == Duty.STORM else 1.0


func _walk_on(sailor: Sailor, delta: float) -> void:
	var reach: float = WALK_SPEED * _deck.sailor_size * _pace() * delta
	while reach > 0.0 and not sailor.path.is_empty():
		var gap: Vector3 = sailor.path[0] - sailor.place
		if gap.length() <= reach:
			sailor.place = sailor.path[0]
			reach -= gap.length()
			sailor.path.remove_at(0)
			continue
		sailor.place += gap.normalized() * reach
		var yaw: float = atan2(-gap.z, gap.x)
		sailor.yaw = lerp_angle(sailor.yaw, yaw, minf(TURN_SPEED * _pace() * delta, 1.0))
		return


func _move_along_yard(sailor: Sailor, delta: float) -> void:
	var ends: PackedVector3Array = _deck.yards[sailor.yard]
	sailor.left -= delta
	if sailor.left <= 0.0:
		sailor.left = randf_range(TASK_TIME.x, TASK_TIME.y)
		sailor.path = [ends[0].lerp(ends[1], randf())]
	var is_moving: bool = not sailor.path.is_empty()
	if is_moving:
		sailor.place = sailor.place.move_toward(
			sailor.path[0], WALK_SPEED * 0.5 * _deck.sailor_size * delta
		)
		if sailor.place.is_equal_approx(sailor.path[0]):
			sailor.path.clear()
	# Toujours face à l'avant : il glisse de côté le long de la vergue.
	sailor.walk = move_toward(sailor.walk, 0.35 * float(is_moving), EASE * delta)
	sailor.work = 1.0
	sailor.phase = fmod(sailor.phase + STEP_RATE * delta, PHASE_LOOP)


## Donne une tâche et le chemin pour y aller.
func _choose(sailor: Sailor) -> void:
	sailor.station = null
	sailor.left = randf_range(TASK_TIME.x, TASK_TIME.y)
	# Celui qui quitte la barre la laisse à un autre.
	var is_relieved: bool = sailor.task == Task.HELM
	if _duty != Duty.RESTING and not is_relieved and _take(sailor, ShipDeck.Post.HELM, Task.HELM):
		sailor.left = HELM_TIME
		return
	if _duty == Duty.FIGHT:
		var guns: ShipDeck.Post = (
			ShipDeck.Post.LARBOARD_GUN if _is_larboard else ShipDeck.Post.STARBOARD_GUN
		)
		if _take(sailor, guns, Task.RAM):
			return
	var task: Task = _pick(SHARES[_duty])
	if task == Task.HAUL and _take(sailor, ShipDeck.Post.ROPE, task):
		return
	if task == Task.LOOKOUT and _take(sailor, ShipDeck.Post.LOOKOUT, task):
		return
	if task == Task.HAUL or task == Task.LOOKOUT:
		task = Task.BUCKET if _duty == Duty.STORM or _duty == Duty.FIGHT else Task.SCRUB
	sailor.task = task
	_send(sailor, _roomy_point(sailor))
	if task == Task.SACK or task == Task.BUCKET:
		# Le temps de poser sa charge, et il repart.
		sailor.left = randf_range(0.4, 1.4)


## Vrai s'il reste un poste de ce genre sur son pont. Il prend le plus proche.
func _take(sailor: Sailor, post: ShipDeck.Post, task: Task) -> bool:
	var best: ShipDeck.Station
	for station: ShipDeck.Station in _deck.stations(post, sailor.point):
		if _is_taken(station):
			continue
		if best == null or _distance(sailor, station) < _distance(sailor, best):
			best = station
	if best == null:
		return false
	sailor.station = best
	sailor.task = task
	_send(sailor, best.point)
	return true


func _is_taken(station: ShipDeck.Station) -> bool:
	return _sailors.any(func(other: Sailor) -> bool: return other.station == station)


func _distance(sailor: Sailor, station: ShipDeck.Station) -> float:
	return _deck.position_of(station.point).distance_squared_to(sailor.place)


## Un point au hasard, plutôt loin des autres marins.
func _roomy_point(sailor: Sailor) -> int:
	var best: int = sailor.point
	var most: float = -1.0
	for draw: int in 4:
		var point: int = _deck.random_point(sailor.point)
		var room: float = INF
		for other: Sailor in _sailors:
			if other != sailor and other.yard < 0:
				room = minf(room, _deck.position_of(other.point).distance_squared_to(
					_deck.position_of(point)
				))
		if room > most:
			most = room
			best = point
	return best


func _send(sailor: Sailor, point: int) -> void:
	sailor.path = _deck.path(sailor.point, point)
	sailor.point = point


static func _pick(shares: Dictionary) -> Task:
	var draw: float = randf()
	for task: Task in shares:
		draw -= shares[task]
		if draw < 0.0:
			return task
	return shares.keys()[0]


func _draw(index: int) -> void:
	var sailor: Sailor = _sailors[index]
	var drawing: MultiMesh = _drawings[index % LOOKS]
	var rank: int = index / LOOKS
	var size: float = _deck.sailor_size / MODEL_HEIGHT
	drawing.set_instance_transform(rank, Transform3D(
		Basis(Vector3.UP, sailor.yaw).scaled(Vector3.ONE * size), sailor.place
	))
	drawing.set_instance_custom_data(rank, Color(
		sailor.walk, sailor.work, sailor.phase, float(sailor.task)
	))
