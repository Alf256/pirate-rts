class_name ShipCaptain
extends Node3D
## Capitaine à la barre : il gouverne, s'accroche dans la tempête, montre du doigt celui sur qui
## son navire tire, et scrute l'horizon à l'arrêt. La roue, ou la barre franche d'un petit
## navire, tourne avec lui. Du décor, sans effet sur les règles.

const WHEEL: String = "wheel_helm"
const TILLER: String = "tiller_helm"
## Virage qui met la barre à fond, en radians par seconde.
const HARD_TURN: float = 0.8
## Angles de la barre à fond, en radians. Une barre franche va peu loin : le capitaine est à côté.
const WHEEL_ANGLE: float = 5.0
const TILLER_ANGLE: float = 0.14
const STEER_SPEED: float = 1.8
## Coups de mer sur la barre, dans la tempête : part de l'angle à fond, et battement.
const GALE_KICK: float = 0.25
const GALE_BEAT: float = 2.6
## Temps qu'il passe le bras tendu après une bordée, en secondes.
const POINT_TIME: float = 4.0
## À l'arrêt, il regarde au loin pendant la première partie de ce cycle, puis donne ses ordres.
const REST_CYCLE: float = 16.0
const LOOK_TIME: float = 9.0
const LOOK_AROUND: float = 1.1
const TURN_SPEED: float = 5.0
## Vitesse à laquelle ses bras quittent un geste, puis prennent le suivant.
const EASE: float = 4.0
const STEP_RATE: float = 9.4

var _faction: int
var _size: float
var _place: Vector3
## La pièce qui tourne, et vrai si c'est une barre franche.
var _helm: Node3D
var _has_tiller: bool = false
var _duty: ShipCrew.Duty = ShipCrew.Duty.SAILING
var _task: ShipCrew.Task
var _drawing := MultiMesh.new()
var _instance := MultiMeshInstance3D.new()
var _is_admiral: bool = false
var _time: float = 0.0
var _turning: float = 0.0
## Angle de la barre, de -1 à 1.
var _angle: float = 0.0
var _yaw: float = 0.0
var _work: float = 1.0
var _point_left: float = 0.0
var _point_yaw: float = 0.0


## `model` : navire à l'échelle de la carte, qui le porte et le balance avec lui.
static func board(model: Node3D, faction: int) -> ShipCaptain:
	var captain := ShipCaptain.new()
	captain.name = "Captain"
	captain._faction = faction
	captain._size = ShipDeck.of(model).sailor_size
	captain._place = ShipModels.places(model, "captain")[0]
	captain._helm = model.find_child(WHEEL, true, false)
	if captain._helm == null:
		captain._helm = model.find_child(TILLER, true, false)
		captain._has_tiller = true
	captain._task = captain._steering_task()
	captain._drawing.transform_format = MultiMesh.TRANSFORM_3D
	captain._drawing.use_custom_data = true
	captain._drawing.instance_count = 1
	captain._instance.multimesh = captain._drawing
	captain.add_child(captain._instance)
	captain._dress()
	model.add_child(captain)
	captain._draw()
	return captain


## Celui du navire amiral porte la cape, la plume et la longue-vue.
func wear(is_admiral: bool) -> void:
	if is_admiral != _is_admiral:
		_is_admiral = is_admiral
		_dress()


func is_admiral() -> bool:
	return _is_admiral


func show_duty(duty: ShipCrew.Duty) -> void:
	_duty = duty


## Il tend le bras de ce côté, dans le repère du navire, puis reprend la barre.
func point(yaw: float) -> void:
	_point_left = POINT_TIME
	_point_yaw = yaw


## `turning` : virage du navire, en radians par seconde, positif vers tribord.
func steer(turning: float) -> void:
	_turning = turning


func task() -> ShipCrew.Task:
	return _task


## De -1, à fond vers bâbord, à 1.
func helm_angle() -> float:
	return _angle


## Pieds du capitaine, dans le repère du modèle.
func place() -> Vector3:
	return _place


func yaw() -> float:
	return _yaw


func _process(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null and camera.size > ShipCrew.FAR_VIEW:
		return
	advance(delta)


func advance(delta: float) -> void:
	_time += delta
	_point_left -= delta
	var wanted: ShipCrew.Task = _wanted_task()
	# Il baisse les bras avant de changer de geste.
	_work = move_toward(_work, float(wanted == _task), EASE * delta)
	if _work == 0.0:
		_task = wanted
	_yaw = lerp_angle(_yaw, _wanted_yaw(), minf(TURN_SPEED * delta, 1.0))
	var angle: float = clampf(_turning / HARD_TURN, -1.0, 1.0)
	if _duty == ShipCrew.Duty.STORM:
		angle = clampf(angle + sin(_time * GALE_BEAT) * GALE_KICK, -1.0, 1.0)
	_angle = move_toward(_angle, angle, STEER_SPEED * delta)
	if _has_tiller:
		_helm.rotation.y = _angle * TILLER_ANGLE
	else:
		_helm.rotation.x = _angle * WHEEL_ANGLE
	_draw()


func _steering_task() -> ShipCrew.Task:
	return ShipCrew.Task.TILLER if _has_tiller else ShipCrew.Task.HELM


func _wanted_task() -> ShipCrew.Task:
	if _point_left > 0.0:
		return ShipCrew.Task.POINT
	if _duty != ShipCrew.Duty.RESTING:
		return _steering_task()
	return ShipCrew.Task.LOOKOUT if _is_looking() else ShipCrew.Task.TALK


func _is_looking() -> bool:
	return fmod(_time, REST_CYCLE) < LOOK_TIME


func _wanted_yaw() -> float:
	if _point_left > 0.0:
		return _point_yaw
	if _duty == ShipCrew.Duty.RESTING:
		return sin(_time * 0.5) * LOOK_AROUND
	return 0.0


## Ce que le shader lit : la main suit la barre, les autres gestes suivent le temps.
func _phase() -> float:
	match _task:
		ShipCrew.Task.HELM:
			return _helm.rotation.x * 4.0
		ShipCrew.Task.TILLER:
			return _helm.rotation.y
	return fmod(_time * STEP_RATE, ShipCrew.PHASE_LOOP)


func _dress() -> void:
	var model: Node = FactionModels.CAPTAINS[FactionLook.of(_faction)].instantiate()
	_drawing.mesh = (
		model.find_child("captain_%d" % int(_is_admiral), true, false) as MeshInstance3D
	).mesh
	_instance.material_override = FactionModels.material_of(_drawing.mesh)
	model.free()


func _draw() -> void:
	_drawing.set_instance_transform(0, Transform3D(
		Basis(Vector3.UP, _yaw).scaled(Vector3.ONE * _size / ShipCrew.MODEL_HEIGHT), _place
	))
	_drawing.set_instance_custom_data(0, Color(0.0, _work, _phase(), float(_task)))
