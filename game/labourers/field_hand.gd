class_name FieldHand
extends RefCounted
## Un paysan dans son champ (`FieldWork`). Les deux premiers le récoltent quand il est mûr, puis
## rapportent leur charge à la maison. Le reste du temps, chacun a sa tâche : semer, sarcler,
## porter, regarder pousser, fendre du bois. Ses gestes sont réglés ici, image par image.

enum Chore { WEED, CARRY, SOW, WATCH, CHOP }
enum Act { NONE, SOW, WEED, WATCH, SET_DOWN, CHOP }

## La tâche de chacun, dans l'ordre où ils arrivent.
const CHORES: Array[Chore] = [
	Chore.WEED, Chore.CARRY, Chore.SOW, Chore.WATCH, Chore.CARRY, Chore.CHOP, Chore.SOW, Chore.WATCH,
]
## On sème au tout début, quand la terre est nue.
const SOWING: float = 0.18
## Les récolteurs partent un peu avant l'heure, en part du cycle.
const EARLY: float = 0.03
const STROLL: float = 0.95
const HURRY: float = 1.7
## Le tour de reins des faucheurs, d'un bord à l'autre de leur passage.
const SWAY: float = 0.5
## Le cueilleur va d'un plant à l'autre, sans courir, puis s'arrête. Gestes par seconde.
const PICK_PACE: float = 1.2
const PICKS: float = 0.75
const NO_TOOL: int = -1
const AT: float = 0.03
## Les deux mains sur le panier.
const BASKET_POSE := Vector4(0.75, 0.75, -0.04, 0.0)
const BASKET_ARMS := Vector4(0.45, 0.45, 0.6, 0.6)


## Où aller, ce qu'on y fait, combien de temps, et si l'on y va chargé.
class Stop:
	extends RefCounted
	var place: Vector2
	var act: Act
	var time: float
	var is_loaded: bool
	## Son chemin est déjà cherché.
	var is_under_way: bool = false

	func _init(p_place: Vector2, p_act: Act = Act.NONE, p_time: float = 0.0, loaded: bool = false) -> void:
		place = p_place
		act = p_act
		time = p_time
		is_loaded = loaded


var _figure: MeshInstance3D
var _stroller: Stroller
var _field: FieldWork
var _rank: int
var _dice := RandomNumberGenerator.new()
var _place: Vector2
var _yaw: float = 0.0
var _time: float = 0.0
var _stops: Array[Stop] = []
## Chemin jusqu'à l'arrêt en cours.
var _way: PackedVector2Array = []
var _since: float = 0.0
var _is_reaping: bool = false
## Il a déjà récolté ce champ-ci.
var _has_reaped: bool = false
var _seeds: CPUParticles3D
# La pose en cours, qui glisse vers la suivante.
var _pose := Vector4.ZERO
var _arms := Vector4.ZERO
var _low := Vector2.ZERO
var _work: float = 0.0


static func create(figure: MeshInstance3D, stroller: Stroller, field: FieldWork, rank: int) -> FieldHand:
	var hand := FieldHand.new()
	hand._figure = figure
	hand._stroller = stroller
	hand._field = field
	hand._rank = rank
	hand._dice.seed = hash(Vector3(field.center.x, field.center.y, rank))
	hand._time = rank * 1.7
	hand._place = (
		field.at(field.halves[rank].stand) if rank < FieldWork.REAPERS
		else field.beside_rows(hand._dice.randf())
	)
	hand._put(&"task", LabourersNode.ACT)
	hand._put(&"held", NO_TOOL)
	return hand


func place() -> Vector2:
	return _place


func is_reaping() -> bool:
	return _is_reaping


## Son propre chemin jusqu'à la porte, le soir. `way` : celui de l'équipe, s'il n'en trouve pas.
func way_home(way: Array[Vector3]) -> Array[Vector3]:
	_stops.clear()
	_way = []
	_is_reaping = false
	_put(&"held", NO_TOOL)
	_put(&"carry", 0.0)
	_field.leave_track(_rank, Vector2.INF)
	if _seeds != null:
		_seeds.emitting = false
	var own: Array[Vector3] = [_field.on_ground(_place)]
	var found: PackedVector2Array = [] if _field.path == null else _field.path.from(_place)
	if found.is_empty():
		own.append_array(way)
	for point: Vector2 in found:
		own.append(_field.on_ground(point))
	return own


func advance(delta: float) -> void:
	if not _field.is_seen():
		return
	_time += delta
	var cycle: CropCycle = _field.cycle
	var call: float = cycle.ripe() - EARLY
	if cycle.share < call:
		_has_reaped = false
	if _rank < FieldWork.REAPERS and cycle.share >= call and not _has_reaped and not _is_reaping:
		_is_reaping = true
		_stops.assign([Stop.new(_field.at(_field.halves[_rank].stand))])
		_way = []
	if _is_reaping and _stops.is_empty():
		_reap(delta)
	else:
		_go_on(delta)
	_field.leave_track(_rank, _place)
	_put(&"act_pose", _pose)
	_put(&"act_arms", _arms)
	_put(&"act_low", _low)
	_put(&"work", _work)
	_stroller.go(_field.on_ground(_place), _yaw, delta, true)


func _reap(delta: float) -> void:
	var cycle: CropCycle = _field.cycle
	if cycle.reaped() >= CropHarvest.DONE or cycle.share < cycle.ripe() - EARLY:
		_is_reaping = false
		_has_reaped = cycle.share >= cycle.ripe() - EARLY
		# Il charge la gerbe sur son dos et la rapporte.
		_stops.assign([
			Stop.new(_place, Act.SET_DOWN, 1.4), Stop.new(_field.door(), Act.SET_DOWN, 1.4, true),
		])
		return
	if not _field.is_wheat:
		_pick(delta)
		return
	var half: CropHarvest = _field.halves[_rank]
	var heading: Vector2 = half.heading().rotated(_field.turn)
	var aside: Vector2 = heading.orthogonal() * SWAY * sin(_time * 0.9)
	_place = _place.move_toward(_field.at(half.stand) + aside, HURRY * delta)
	_yaw = lerp_angle(_yaw, -heading.angle(), 1.0 - exp(-6.0 * delta))
	# La faux part vite vers la gauche et revient lentement.
	var beat: float = fposmod(_time * 0.66, 1.0)
	var cut: float = smoothstep(0.0, 0.34, beat) - smoothstep(0.42, 1.0, beat)
	_put(&"held", LabourersNode.Task.SCYTHE)
	_hold(Vector4(0.7, 0.95, -0.34 - 0.1 * sin(beat * PI), lerpf(-0.95, 0.95, cut)),
		Vector4(0.3, 0.6, 0.1, 0.1), Vector2.ZERO, 1.0, delta, 16.0)


## Il s'arrête devant le plant, tend la main vers l'épi, le pose dans son panier, puis passe au
## suivant.
func _pick(delta: float) -> void:
	var half: CropHarvest = _field.halves[_rank]
	var goal: Vector2 = _field.at(half.stand)
	var gap: float = _place.distance_to(goal)
	var yaw: float = -half.pick_heading().rotated(_field.turn).angle()
	_put(&"held", LabourersNode.Task.BASKET)
	if gap > CropHarvest.PASS_WIDTH * 0.6:
		yaw = -_place.angle_to_point(goal)
	_place = _place.move_toward(goal, (PICK_PACE if gap < CropHarvest.PASS_WIDTH else HURRY) * delta)
	_yaw = lerp_angle(_yaw, yaw, 1.0 - exp(-6.0 * delta))
	if gap > AT:
		_since = 0.0
		_hold(BASKET_POSE, BASKET_ARMS, Vector2.ZERO, 1.0, delta, 6.0)
		return
	_since += delta
	var beat: float = fposmod(_since * PICKS, 1.0)
	# La main monte à l'épi, le casse d'un coup de poignet, puis descend au panier.
	var reach: float = smoothstep(0.0, 0.35, beat) - smoothstep(0.55, 0.9, beat)
	_hold(Vector4(lerpf(0.7, 1.75, reach), 0.75, lerpf(-0.2, 0.0, reach), 0.22 * reach),
		Vector4(lerpf(0.55, 0.1, reach), 0.45, lerpf(0.7, 0.15, reach), 0.6), Vector2.ZERO, 1.0, delta, 9.0)


func _go_on(delta: float) -> void:
	if _stops.is_empty():
		_plan()
	var stop: Stop = _stops[0]
	if not stop.is_under_way:
		stop.is_under_way = true
		_way = _field.way(_place, stop.place)
	_put(&"held", LabourersNode.Task.AXE if stop.act == Act.CHOP and _way.is_empty() else NO_TOOL)
	_carry(stop.is_loaded)
	if not _way.is_empty():
		_walk(HURRY if _is_reaping else STROLL, delta)
		if stop.act == Act.SOW:
			_sow(delta)
		elif stop.is_loaded and not _field.is_wheat:
			# Les deux mains sur le panier.
			_hold(BASKET_POSE, BASKET_ARMS, Vector2.ZERO, 1.0, delta, 6.0)
		else:
			_hold(Vector4.ZERO, Vector4.ZERO, Vector2.ZERO, 0.0, delta, 6.0)
		return
	_since += delta
	_act(stop, delta)
	if _since >= stop.time:
		_since = 0.0
		_stops.pop_front()
		if stop.act == Act.SOW and _seeds != null:
			_seeds.emitting = false


## Une gerbe sur l'épaule au champ de blé, un panier d'épis au champ de maïs.
func _carry(is_loaded: bool) -> void:
	var has_sheaf: bool = is_loaded and _field.is_wheat
	_put(&"carry", float(has_sheaf))
	_put(&"cargo", Goods.FOOD if has_sheaf else Goods.NONE)
	if is_loaded and not has_sheaf:
		_put(&"held", LabourersNode.Task.BASKET)


func _walk(pace: float, delta: float) -> void:
	var next: Vector2 = _way[0]
	if _place.distance_to(next) > AT:
		_yaw = -_place.angle_to_point(next)
	_place = _place.move_toward(next, pace * delta)
	if _place.distance_to(next) <= AT:
		_way.remove_at(0)


## Ce qu'il va faire maintenant.
func _plan() -> void:
	var cycle: CropCycle = _field.cycle
	var chore: Chore = CHORES[_rank % CHORES.size()]
	if chore == Chore.SOW and cycle.share < SOWING:
		var half: CropHarvest = _field.halves[int(_rank > 4)]
		var index: int = _dice.randi() % half.pass_count()
		_stops.assign([
			Stop.new(_field.at(half.point(index, 0.0))),
			Stop.new(_field.at(half.point(index, half.span(index))), Act.SOW),
		])
		return
	if chore == Chore.CHOP and _field.block() != null:
		var log_place: Vector2 = MapSpace.to_map(_field.block().global_position)
		var side := MapSpace.to_map(_field.block().global_basis * Vector3(-0.45, 0.0, 0.0))
		_stops.assign([Stop.new(log_place + side, Act.CHOP, _dice.randf_range(25.0, 40.0))])
		return
	if chore == Chore.CARRY:
		_stops.assign([
			Stop.new(_field.beside_rows(_dice.randf()), Act.SET_DOWN, 1.4),
			Stop.new(_field.door(), Act.SET_DOWN, 1.4, true),
			Stop.new(_field.beside_rows(_dice.randf()), Act.WATCH, 2.0),
		])
		return
	if chore == Chore.WATCH or chore == Chore.CHOP:
		_stops.assign([
			Stop.new(_field.beside_rows(_dice.randf()), Act.WATCH, _dice.randf_range(2.0, 5.0))
		])
		return
	# On ne sarcle plus un champ que l'on récolte.
	var is_busy: bool = cycle.share >= cycle.ripe() - EARLY
	_stops.assign([Stop.new(
		_field.beside_rows(_dice.randf()) if is_busy else _field.among_rows(_dice.randf()),
		Act.WATCH if is_busy else Act.WEED, _dice.randf_range(3.0, 6.0)
	)])


func _act(stop: Stop, delta: float) -> void:
	match stop.act:
		Act.SET_DOWN:
			_hold(Vector4(1.0, 1.0, -0.55, 0.0), Vector4(0.3, 0.3, 0.2, 0.2), Vector2(0, 0.5), 1.0, delta, 5.0)
		Act.WEED:
			var pull: float = 0.5 + 0.5 * sin(_since * 3.4)
			_hold(Vector4(lerpf(0.95, 0.6, pull), 0.8, lerpf(-0.95, -0.7, pull), 0.15),
				Vector4(0.3, 0.4, 0.2, 0.3), Vector2(0, 0.9), 1.0, delta, 7.0)
		Act.WATCH:
			_face(_field.at(Vector2(0.0, -1.0)), delta)
			_hold(Vector4(0.95 + 0.1 * sin(_since * 1.8), 0.1, -0.3, 0.1), Vector4(0.2, 0.1, 0.3, 0.2),
				Vector2(0, 0.25), 1.0, delta, 4.0)
		Act.CHOP:
			_face(MapSpace.to_map(_field.block().global_position) if _field.block() != null else _place, delta)
			var beat: float = fposmod(_since * 0.5, 1.0)
			var up: float = smoothstep(0.1, 0.6, beat) - smoothstep(0.66, 0.76, beat)
			_hold(Vector4(lerpf(0.75, 2.6, up), lerpf(0.8, 2.5, up), lerpf(-0.42, 0.08, up), 0.0),
				Vector4(0.45, 0.45, 0.1, 0.1), Vector2(0, lerpf(0.4, 0.0, up)), 1.0, delta, 16.0)
		_:
			_hold(Vector4.ZERO, Vector4.ZERO, Vector2.ZERO, 0.0, delta, 6.0)


## La main plonge dans le sac, puis lance en arc de cercle.
func _sow(delta: float) -> void:
	var beat: float = fposmod(_time * 0.75, 1.0)
	var cast: float = smoothstep(0.45, 0.8, beat) - smoothstep(0.85, 1.0, beat) * 0.6
	_hold(Vector4(lerpf(0.5, 1.15, cast), 0.75, -0.06, lerpf(0.35, -0.6, cast)),
		Vector4(lerpf(0.75, -0.35, cast), 0.7, lerpf(0.9, 0.1, cast), 1.1), Vector2.ZERO, 1.0, delta, 12.0)
	if _seeds == null:
		_seeds = _field.seeds()
	var body: Transform3D = _figure.global_transform.orthonormalized()
	_seeds.global_position = body * Vector3(0.3, 0.5, 0.12)
	_seeds.direction = body.basis * Vector3(0.7, 0.25, 0.6)
	_seeds.emitting = beat > 0.55 and beat < 0.85


func _face(target: Vector2, delta: float) -> void:
	if _place.distance_to(target) > AT:
		_yaw = lerp_angle(_yaw, -_place.angle_to_point(target), 1.0 - exp(-6.0 * delta))


## Glisse vers cette pose : bras droit, bras gauche, buste, torsion ; mains vers le milieu et
## coudes ; un genou en terre et dos rond. `work` : la part du geste.
func _hold(pose: Vector4, arms: Vector4, low: Vector2, work: float, delta: float, speed: float) -> void:
	var part: float = 1.0 - exp(-speed * delta)
	_pose = _pose.lerp(pose, part)
	_arms = _arms.lerp(arms, part)
	_low = _low.lerp(low, part)
	_work = lerpf(_work, work, part)


func _put(parameter: StringName, value: Variant) -> void:
	_figure.set_instance_shader_parameter(parameter, value)
