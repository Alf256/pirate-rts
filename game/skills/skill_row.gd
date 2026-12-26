class_name SkillRow
extends Button
## Ligne d'une compétence dans le livre de bord : icône, effet, prix, et l'acheter d'un clic.

## Opacité d'une compétence encore verrouillée.
const LOCKED_ALPHA: float = 0.6

var _skill: int

@onready var _icon: TextureRect = $Icon
@onready var _name: Label = $Name
@onready var _effect: Label = $Effect
@onready var _mark: SkillMark = $Mark


func setup(skill: int, balance: Balance) -> void:
	_skill = skill
	_icon.texture = SkillArt.ICONS[skill]
	_name.text = SkillText.NAMES[skill]
	_effect.text = SkillText.effect(skill, balance)


func show_player(player: Player, balance: Balance, is_open: bool) -> void:
	var refusal: String = SkillSystem.learn_refusal(balance, player, _skill)
	var state: SkillMark.State = SkillMark.State.AVAILABLE
	if _skill in player.skills:
		state = SkillMark.State.LEARNED
	elif not is_open:
		state = SkillMark.State.LOCKED
	elif refusal != "":
		state = SkillMark.State.TOO_DEAR
	disabled = refusal != ""
	mouse_default_cursor_shape = CURSOR_ARROW if disabled else CURSOR_POINTING_HAND
	tooltip_text = refusal if refusal != "" else "Cliquez pour acquérir cette compétence"
	for part: CanvasItem in [_icon, _name, _effect]:
		part.modulate.a = LOCKED_ALPHA if state == SkillMark.State.LOCKED else 1.0
	_mark.show_state(
		state, SkillText.price(balance.skill_costs[Skill.stage_of(_skill)]),
		SkillArt.SEALS[Skill.specialty_of(_skill)]
	)
