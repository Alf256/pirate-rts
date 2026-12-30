class_name Limbing
extends RefCounted
## Ce que fait un bûcheron quand son arbre tombe : il recule, l'ébranche, une branche après
## l'autre, coupe le tronc en deux et charge une bille sur son épaule.

enum Step { BACK_AWAY, LIMB, SPLIT, LOAD, DONE }

## Allure d'une branche à l'autre, en unités par seconde.
const PACE: float = 1.2
const AT: float = 0.03
## Il regarde tomber l'arbre un peu en arrière.
const RETREAT: float = 0.5
const WATCH_TIME: float = FallingTree.FALL_TIME + 0.3
## Coups par branche, puis pour couper le tronc.
const LIMB_BLOWS: int = 2
const SPLIT_BLOWS: int = 3
## Il se baisse, puis se relève avec la bille.
const STOOP_TIME: float = 0.75
const LOAD_TIME: float = 1.5
## Hauteur du bois couché.
const WOOD_HEIGHT: float = 0.3
## La bille sur son épaule, dans le repère de la figure, en unités de carte.
const SHOULDER := Vector3(-0.05, 0.57, 0.14)
const LOADED_ARMS := Vector4(0.25, 0.1, 1.35, 0.3)
const LOADED_POSE := Vector4(2.45, 0.4, -0.12, 0.0)

var place: Vector2
var yaw: float
var tree: LimbedTree
var billet: Billet

var _pose: WorkPose
var _strokes: AxeStrokes
var _root: Vector2
var _away: Vector2
## Où il regarde quand il frappe l'arbre couché.
var _facing: Vector2
var _step: Step = Step.BACK_AWAY
var _since: float = 0.0
var _limb: int = 0
## Il est arrivé devant son ouvrage.
var _is_there: bool = false


## `start` et `start_yaw` : là où il se tient. `side` : le côté du tronc où il se mettra.
func _init(
	pose: WorkPose, strokes: AxeStrokes, start: Vector2, start_yaw: float, root: Vector2,
	facing: Vector2
) -> void:
	_pose = pose
	_strokes = strokes
	place = start
	yaw = start_yaw
	_root = root
	_away = start + root.direction_to(start) * RETREAT
	_facing = facing


func is_done() -> bool:
	return _step == Step.DONE


## L'arbre est à terre : à lui de l'ébrancher.
func wants_tree() -> bool:
	return tree == null and _since >= WATCH_TIME


func facing() -> Vector2:
	return _facing


func advance(delta: float) -> void:
	_since += delta
	match _step:
		Step.BACK_AWAY:
			place = place.move_toward(_away, PACE * delta)
			_pose.hold(Vector4(0.3, 0.5, 0.06, 0.0), Vector4(0.1, 0.2, 0.4, 0.3), Vector2.ZERO, delta, 7.0)
			if tree != null:
				_pose.put(&"act_axe", 1.0)
				_next(Step.LIMB)
		Step.LIMB:
			if not _reach(tree.limb(_limb), delta):
				return
			if _since >= AxeStrokes.BEAT * (LIMB_BLOWS - 1 + AxeStrokes.HIT) and tree.is_hanging(_limb):
				tree.drop(_limb)
				_strokes.scatter(_wood(tree.limb(_limb)), AxeStrokes.LEAF)
			if _since >= AxeStrokes.BEAT * LIMB_BLOWS:
				_limb += 1
				_next(Step.LIMB if _limb < tree.bunch_count() else Step.SPLIT)
		Step.SPLIT:
			if _reach(tree.split_point(), delta) and _since >= AxeStrokes.BEAT * SPLIT_BLOWS:
				_next(Step.LOAD)
		Step.LOAD:
			_load(delta)


## Vrai s'il est devant ce bois couché, où il frappe. Sinon il y va.
func _reach(target: Vector2, delta: float) -> bool:
	var stand: Vector2 = target - AxeStrokes.reach_lying().rotated(_facing.angle())
	if not _is_there:
		_is_there = _walk(stand, delta)
		_since = 0.0
		_pose.hold(Vector4(0.62, 0.0, 0.0, 0.0), Vector4(0.1, 0.0, 1.75, 0.0), Vector2.ZERO, delta, 7.0)
		return false
	_turn(MapSpace.to_yaw(_facing.angle()), delta)
	_strokes.strike(_since, true, _wood(target), delta)
	return true


func _load(delta: float) -> void:
	if not _is_there:
		var stand: Vector2 = tree.billet_point() - _facing * 0.42
		_is_there = _walk(stand, delta)
		_since = 0.0
		return
	_turn(MapSpace.to_yaw(_facing.angle()), delta)
	if _since < STOOP_TIME:
		_pose.hold(Vector4(0.9, 0.9, -0.95, 0.0), Vector4(0.2, 0.2, 0.1, 0.1), Vector2(0, 1), delta, 9.0)
		return
	if billet == null:
		_pose.put(&"held", WorkPose.NO_TOOL)
		billet = tree.split()
	hold_loaded(_pose, delta)
	if _since >= LOAD_TIME:
		_step = Step.DONE


static func hold_loaded(pose: WorkPose, delta: float) -> void:
	pose.hold(LOADED_POSE, LOADED_ARMS, Vector2.ZERO, delta, 6.0)


## La bille, de l'herbe à son épaule : de 0 à 1.
func lifted() -> float:
	return smoothstep(STOOP_TIME, LOAD_TIME, _since)


## La bille sur l'épaule de cette figure.
static func on_shoulder(figure: MeshInstance3D, stride: float) -> Transform3D:
	var body: Transform3D = figure.global_transform.orthonormalized()
	return Transform3D(
		body.basis * Basis(Vector3.BACK, PI * 0.5 + 0.12),
		body * (SHOULDER + Vector3.UP * absf(sin(stride)) * 0.02)
	)


func _walk(goal: Vector2, delta: float) -> bool:
	if place.distance_to(goal) > AT:
		_turn(MapSpace.to_yaw(place.angle_to_point(goal)), delta)
	place = place.move_toward(goal, PACE * delta)
	return place.distance_to(goal) <= AT


func _turn(wanted: float, delta: float) -> void:
	yaw = lerp_angle(yaw, wanted, 1.0 - exp(-12.0 * delta))


func _next(step: Step) -> void:
	_step = step
	_since = 0.0
	_is_there = false


func _wood(target: Vector2) -> Vector3:
	return tree.ground_at(target) + Vector3.UP * WOOD_HEIGHT
