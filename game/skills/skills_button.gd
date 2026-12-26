class_name SkillsButton
extends TextureButton
## Le livre de bord fermé, avec les points de compétence à dépenser. Il brille tant qu'il en
## reste.

const PULSE: float = 0.9
const DIMMEST: float = 0.25

var _pulse: Tween

@onready var _glow: TextureRect = $Glow
@onready var _points: Label = $Points


func show_player(player: Player) -> void:
	var points: int = player.skill_points
	_points.text = str(points)
	_points.visible = points > 0
	tooltip_text = "Livre de bord (K) : %s" % (
		"aucun point de compétence" if points == 0
		else "%d point%s de compétence à dépenser" % [points, "s" if points > 1 else ""]
	)
	_shine(points > 0)


func is_shining() -> bool:
	return _glow.visible


func _shine(is_shining_now: bool) -> void:
	if is_shining_now == _glow.visible:
		return
	_glow.visible = is_shining_now
	if _pulse != null:
		_pulse.kill()
	if is_shining_now:
		_pulse = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		_pulse.tween_property(_glow, ^"modulate:a", 1.0, PULSE).from(DIMMEST)
		_pulse.tween_property(_glow, ^"modulate:a", DIMMEST, PULSE)
