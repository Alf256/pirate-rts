class_name WorkPose
extends RefCounted
## La pose d'un ouvrier dont le jeu règle les gestes image par image (`LabourersNode.ACT`) : elle
## glisse d'un geste au suivant, sans à-coup.

const NO_TOOL: int = -1

## Bras droit, bras gauche, buste, torsion ; mains vers le milieu et coudes ; genou en terre et
## dos rond ; part du geste.
var _pose := Vector4.ZERO
var _arms := Vector4.ZERO
var _low := Vector2.ZERO
var _work: float = 0.0
var _figure: MeshInstance3D


func _init(figure: MeshInstance3D) -> void:
	_figure = figure
	put(&"task", LabourersNode.ACT)
	put(&"held", NO_TOOL)


func put(parameter: StringName, value: Variant) -> void:
	_figure.set_instance_shader_parameter(parameter, value)


## `speed` : raideur avec laquelle il rejoint cette pose.
func hold(
	pose: Vector4, arms: Vector4, low: Vector2, delta: float, speed: float, work: float = 1.0
) -> void:
	var part: float = 1.0 - exp(-speed * delta)
	_pose = _pose.lerp(pose, part)
	_arms = _arms.lerp(arms, part)
	_low = _low.lerp(low, part)
	_work = lerpf(_work, work, part)
	put(&"act_pose", _pose)
	put(&"act_arms", _arms)
	put(&"act_low", _low)
	put(&"work", _work)


## Les bras ballants, au pas.
func rest(delta: float) -> void:
	hold(Vector4.ZERO, Vector4.ZERO, Vector2.ZERO, delta, 6.0, 0.0)
