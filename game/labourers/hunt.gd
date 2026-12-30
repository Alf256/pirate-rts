class_name Hunt
extends RefCounted
## Une chasse à deux : ils sortent du camp et s'approchent, l'un tire, ils dépècent la bête, puis
## rapportent la carcasse et la peau roulée à la cabane.

enum Step { APPROACH, AIM, FETCH, SKIN, LIFT, CARRY, SET_DOWN, OVER }

const WALK: float = 1.35
const STALK: float = 0.95
const LOADED: float = 1.05
## Ils se baissent à cette distance de la bête, et tirent de celle-ci.
const STALK_FROM: float = 7.0
const RANGE: float = 4.0
## Le second reste en arrière, sur le côté.
const BEHIND := Vector2(-0.9, 1.0)
const AIM_TIME: float = 1.6
## Le tireur attend que la fumée passe.
const AFTER_SHOT: float = 1.0
const SKIN_TIME: float = 6.6
## Du premier coup de couteau à la dernière bande de peau.
const FLAY_TIME: float = 5.2
## Il faut un instant au second pour prendre le bord de la peau.
const MATE_LATE: float = 0.4
const LIFT_TIME: float = 1.5
const STOOP_TIME: float = 0.75
const LAY_TIME: float = 1.2
const SHOT: Array[PackedScene] = [
	preload("res://game/soldiers/musket_flash.tscn"),
	preload("res://game/soldiers/musket_smoke.tscn"),
]
## Les soldats tirent en rang ; il est seul.
const BORE := Vector3(0.04, 0.04, 0.04)
const MUZZLE := Vector3(0.52, 0.42, 0.0)
const KNEEL := Vector2(1, 0)
const STOOP_POSE := Vector4(0.9, 0.9, -0.95, 0.0)
const STOOP_ARMS := Vector4(0.3, 0.3, 0.1, 0.1)
const CARCASS_POSE := Vector4(2.5, 2.4, -0.2, 0.0)
const CARCASS_ARMS := Vector4(0.2, 0.2, 1.45, 1.4)
const ROLL_POSE := Vector4(2.45, 0.25, -0.08, 0.0)
const ROLL_ARMS := Vector4(0.2, 0.1, 1.35, 0.2)
## La peau roulée, sur son épaule, dans le repère de la figure, en unités de carte.
const SHOULDER := Vector3(-0.02, 0.67, 0.13)

var prey: Prey

var _camp: TrapperCamp
var _first: Trapper
var _mate: Trapper
var _step: Step = Step.APPROACH
var _since: float = 0.0
var _target: Vector2
var _stand: Vector2
var _mate_stand: Vector2
var _is_mate_there: bool = false
var _roll: HideRoll


static func create(camp: TrapperCamp, first: Trapper, mate: Trapper) -> Hunt:
	var hunt := Hunt.new()
	hunt._camp = camp
	hunt._first = first
	hunt._mate = mate
	hunt._target = camp.herd.prey_place()
	# Le dernier bout de chemin est dégagé : il tire de là.
	var way: PackedVector2Array = camp.way(first.place, hunt._target)
	var before: Vector2 = way[-2] if way.size() > 1 else first.place
	var ahead: Vector2 = before.direction_to(hunt._target)
	hunt._stand = hunt._target - ahead * minf(RANGE, before.distance_to(hunt._target))
	hunt._mate_stand = hunt._stand + BEHIND.rotated(ahead.angle())
	return hunt


func has(trapper: Trapper) -> bool:
	return trapper == _first or trapper == _mate


func is_over() -> bool:
	return _step == Step.OVER


## Ils laissent tout là.
func call_off() -> void:
	_step = Step.OVER
	if prey != null:
		prey.queue_free()
	if _roll != null:
		_roll.queue_free()


func advance(trapper: Trapper, delta: float) -> void:
	if trapper == _mate:
		_help(delta)
		return
	_since += delta
	_lead(delta)


func _lead(delta: float) -> void:
	match _step:
		Step.APPROACH:
			if not _camp.herd.has_prey():
				# Une autre a été prise entre-temps.
				call_off()
			elif _approach(_first, _stand, delta):
				_next(Step.AIM)
		Step.AIM:
			_aim(delta)
		Step.FETCH:
			_first.hold_gun(0.0, delta)
			if _first.go_to(_beside(-0.12, 0.52), WALK, delta) and prey.is_down():
				_next(Step.SKIN if _camp.herd.is_skinned() else Step.LIFT)
		Step.SKIN:
			_skin(delta)
		Step.LIFT:
			_first.sling(Trapper.Gun.SLUNG, delta)
			if _since < STOOP_TIME:
				_first.pose.hold(STOOP_POSE, STOOP_ARMS, Vector2(0, 1), delta, 9.0)
			else:
				_first.pose.hold(CARCASS_POSE, CARCASS_ARMS, Vector2.ZERO, delta, 6.0)
				prey.wear(_first.figure, _first.stroller.gait.stride, smoothstep(STOOP_TIME, LIFT_TIME, _since))
			if _since >= LIFT_TIME:
				_next(Step.CARRY)
		Step.CARRY:
			_first.pose.hold(CARCASS_POSE, CARCASS_ARMS, Vector2.ZERO, delta, 6.0)
			prey.wear(_first.figure, _first.stroller.gait.stride, 1.0)
			if _first.go_to(_camp.door(), LOADED, delta):
				_next(Step.SET_DOWN)
		Step.SET_DOWN:
			# Il la rentre : elle passe la porte avec lui.
			_first.pose.hold(STOOP_POSE, STOOP_ARMS, Vector2(0, 0.6), delta, 6.0)
			prey.visible = false
			if _since >= LAY_TIME and (_roll == null or not _roll.visible):
				call_off()


func _help(delta: float) -> void:
	match _step:
		Step.APPROACH:
			_approach(_mate, _mate_stand, delta)
		Step.AIM:
			_approach(_mate, _mate_stand, delta)
			_mate.face(_target, delta)
		Step.FETCH:
			_mate.hold_gun(0.0, delta)
			_is_mate_there = _mate.go_to(_beside(0.95, -0.1), WALK, delta)
		Step.SKIN:
			_wind_hide(delta)
		_:
			_take_hide(delta)


## Vrai quand il est en place.
func _approach(trapper: Trapper, stand: Vector2, delta: float) -> bool:
	var is_near: bool = trapper.place.distance_to(_target) < STALK_FROM and not _is_shot()
	trapper.hold_gun(0.85 if is_near else 0.0, delta)
	return trapper.go_to(stand, STALK if is_near else WALK, delta)


func _is_shot() -> bool:
	return prey != null


## Un genou en terre, il épaule, tire, et le recul le secoue.
func _aim(delta: float) -> void:
	_first.face(_target, delta)
	var since: float = _since - AIM_TIME
	var kick: float = exp(-since * 7.0) if since >= 0.0 else 0.0
	_first.sling(Trapper.Gun.AIMED, delta)
	_first.pose.hold(
		Vector4(-0.1, 1.0, kick * 0.16, 0.0), Vector4(0.5, 0.6, 1.9, 0.45), KNEEL, delta,
		20.0 if kick > 0.2 else 6.0
	)
	if since >= 0.0 and prey == null:
		if not _camp.herd.has_prey():
			call_off()
			return
		prey = _camp.herd.shoot_prey(_first.place)
		_camp.add(prey)
		_smoke()
	if since >= AFTER_SHOT:
		_next(Step.FETCH)


func _smoke() -> void:
	var body: Transform3D = _first.figure.global_transform.orthonormalized()
	for scene: PackedScene in SHOT:
		var burst: CPUParticles3D = scene.instantiate()
		burst.top_level = true
		burst.emission_box_extents = BORE
		_camp.add(burst)
		burst.global_transform = body.translated_local(MUZZLE)
		burst.finished.connect(burst.queue_free)
		burst.emitting = true


## Il coupe, puis tire la peau vers la tête.
func _skin(delta: float) -> void:
	_first.face(_target + prey.forward() * 0.1, delta)
	_first.sling(Trapper.Gun.SLUNG, delta)
	var saw: float = sin(_since * 9.0) * 0.2
	var pull: float = smoothstep(0.55, 0.9, sin(_since * 1.7))
	_first.pose.hold(
		Vector4(0.75 + saw + pull * 0.5, 0.65 - saw * 0.4 + pull * 0.9, -0.62 + pull * 0.35, 0.22 * sin(_since * 1.7)),
		Vector4(0.45, 0.3, 0.25, 0.3), KNEEL, delta, 14.0
	)
	prey.flay(clampf(_since / FLAY_TIME, 0.0, 1.0))
	if _since >= SKIN_TIME and _is_mate_there:
		_next(Step.LIFT)


## Il roule la peau pendant que l'autre la détache.
func _wind_hide(delta: float) -> void:
	if not _is_mate_there:
		_is_mate_there = _mate.go_to(_beside(0.95, -0.1), WALK, delta)
		return
	_mate.face(_target, delta)
	_mate.sling(Trapper.Gun.SLUNG, delta)
	var turning: float = 0.22 * sin(_since * 5.0)
	_mate.pose.hold(
		Vector4(0.9 + turning, 0.9 + turning, -0.6, 0.0), Vector4(0.25, 0.25, 0.35, 0.35), KNEEL, delta, 12.0
	)
	if _roll == null:
		_roll = HideRoll.create(_camp.herd.fur())
		_camp.add(_roll)
	var share: float = clampf((_since - MATE_LATE) / (FLAY_TIME - MATE_LATE), 0.0, 1.0)
	var body: Transform3D = _mate.figure.global_transform.orthonormalized()
	var from: Vector2 = _target + prey.forward() * lerpf(-0.2, 0.22, share) * prey.size
	_roll.wind(share, Transform3D(
		body.basis * Basis(Vector3.RIGHT, PI * 0.5), body * Vector3(0.36, 0.1 * share + 0.02, 0.0)
	), _camp.on_ground(from) + Vector3.UP * 0.12)


## La peau sur l'épaule, il suit son compagnon. Sans peau à porter, il rentre au camp.
func _take_hide(delta: float) -> void:
	if _roll == null:
		_mate.stay_busy(delta)
		return
	if not _roll.visible:
		_mate.hold_gun(0.0, delta)
		return
	var time: float = _since if _step == Step.LIFT else LIFT_TIME
	if time < STOOP_TIME:
		_mate.pose.hold(STOOP_POSE, STOOP_ARMS, Vector2(0, 1), delta, 9.0)
	else:
		_mate.pose.hold(ROLL_POSE, ROLL_ARMS, Vector2.ZERO, delta, 6.0)
	var share: float = smoothstep(STOOP_TIME * 0.8, LIFT_TIME, time)
	var body: Transform3D = _mate.figure.global_transform.orthonormalized()
	var spot: Vector3 = Vector3(0.36, 0.12, 0.0).lerp(SHOULDER, share)
	_roll.carry(Transform3D(
		body.basis * Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.BACK, share * 1.5),
		body * (spot + Vector3(0.12, 0.1, 0.0) * sin(share * PI))
	))
	if _step != Step.LIFT and _mate.go_to(_camp.door(), LOADED * 0.94, delta):
		_roll.visible = false


## Une place contre la bête couchée : le long d'elle, puis du côté de son dos.
func _beside(along: float, aside: float) -> Vector2:
	var reach: float = lerpf(0.55, 1.0, minf(prey.size, 1.0))
	return prey.place() + (prey.forward() * along + prey.back() * aside) * reach


func _next(step: Step) -> void:
	_step = step
	_since = 0.0
