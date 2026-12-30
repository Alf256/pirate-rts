class_name AxeStrokes
extends RefCounted
## Les coups de hache d'un bûcheron, et où se tenir pour que le fer entre dans le bois.

## Secondes d'un coup au suivant.
const BEAT: float = 0.82
## Le fer entre d'autant dans le bois, en unités de carte.
const BITE: float = 0.05
## Le fer au moment du coup, dans le repère de la figure : devant, puis à sa droite. Le coup de
## côté finit à sa gauche, l'autre tombe droit devant.
const SIDE_EDGE := Vector2(1.74, -1.41)
const DOWN_EDGE := Vector2(2.0, -0.05)
## Bras, buste et torsion, puis mains et coudes : au moment du coup, puis hache levée.
const SIDE_BLOW: Array[Vector4] = [
	Vector4(0.85, -0.2, -0.24, -0.45), Vector4(0.6, 0.7, 0.0, 1.35),
	Vector4(1.3, 0.4, 0.0, 1.1), Vector4(0.7, 0.5, 0.4, 1.35),
]
const DOWN_BLOW: Array[Vector4] = [
	Vector4(0.9, -0.1, -0.3, 0.0), Vector4(0.6, 0.7, 0.1, 1.35),
	Vector4(2.2, 2.6, 0.1, 0.0), Vector4(0.6, 0.6, 0.9, 0.5),
]
const SIDE_KNEES: float = 0.25
const DOWN_KNEES: float = 0.4
## Quand le fer touche, en part d'un coup.
const HIT: float = 0.78
const CHIP := Color(0.88, 0.7, 0.42)
const LEAF := Color(0.3, 0.48, 0.12)

var _pose: WorkPose
var _chips: CPUParticles3D
var _hits: int = 0


## `stage` : le noeud qui porte les copeaux.
func _init(pose: WorkPose, stage: Node3D) -> void:
	_pose = pose
	_chips = _create_chips()
	stage.add_child(_chips)


## De la place du bûcheron au milieu d'un tronc debout, dans son repère.
static func reach_standing(radius: float) -> Vector2:
	var blow: Vector2 = SIDE_EDGE.orthogonal().normalized()
	return SIDE_EDGE * ModelScale.TOWNSFOLK + blow * maxf(radius - BITE, 0.0)


## De même jusqu'au point à frapper sur un tronc couché devant lui.
static func reach_lying() -> Vector2:
	return DOWN_EDGE * ModelScale.TOWNSFOLK


## `time` : depuis le premier coup. `target` : le bois frappé, dans la scène. Renvoie vrai quand
## le fer touche.
func strike(time: float, is_down: bool, target: Vector3, delta: float) -> bool:
	var beat: float = fposmod(time / BEAT, 1.0)
	var raised: float = smoothstep(0.12, 0.6, beat) - smoothstep(0.7, 0.8, beat)
	var blow: Array[Vector4] = DOWN_BLOW if is_down else SIDE_BLOW
	_pose.put(&"held", LabourersNode.Task.AXE)
	_pose.hold(
		blow[0].lerp(blow[2], raised), blow[1].lerp(blow[3], raised),
		Vector2(0.0, (DOWN_KNEES if is_down else SIDE_KNEES) * (1.0 - raised)), delta, 30.0
	)
	var hits: int = int(time / BEAT + 1.0 - HIT)
	if hits == _hits:
		return false
	_hits = hits
	if hits > 0:
		scatter(target, CHIP)
	return hits > 0


func scatter(place: Vector3, color: Color) -> void:
	_chips.color = color
	_chips.global_position = place
	_chips.restart()


func _create_chips() -> CPUParticles3D:
	var chip := BoxMesh.new()
	chip.size = Vector3(0.05, 0.014, 0.032)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.95
	chip.material = paint
	var chips := CPUParticles3D.new()
	chips.mesh = chip
	chips.amount = 9
	chips.lifetime = 0.7
	chips.one_shot = true
	chips.emitting = false
	chips.explosiveness = 1.0
	chips.local_coords = false
	chips.direction = Vector3.UP
	chips.spread = 50.0
	chips.initial_velocity_min = 0.8
	chips.initial_velocity_max = 1.7
	chips.gravity = Vector3(0, -4.5, 0)
	chips.angular_velocity_min = -400.0
	chips.angular_velocity_max = 400.0
	chips.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return chips
