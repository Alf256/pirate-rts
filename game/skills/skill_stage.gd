class_name SkillStage
extends VBoxContainer
## Un étage de l'arbre : son titre, ce qu'il attend pour s'ouvrir, et ses compétences.

signal order_given(order: Order)

const ROW_SCENE: PackedScene = preload("res://game/skills/skill_row.tscn")

var _stage: int
var _rows: Array[SkillRow] = []

@onready var _name: Label = $Heading/Name
@onready var _reason: Label = $Heading/Reason


func setup(specialty: int, stage: int, balance: Balance) -> void:
	_stage = stage
	_name.text = "Étage %s" % SkillText.STAGES[stage]
	for skill: Skill in balance.skills_in(specialty, stage):
		var row: SkillRow = ROW_SCENE.instantiate()
		add_child(row)
		row.setup(skill)
		row.pressed.connect(func() -> void: order_given.emit(SkillSystem.learn_order(skill)))
		_rows.append(row)


func show_player(player: Player, balance: Balance) -> void:
	var lacking: int = 0
	if _stage > 0:
		lacking = balance.skill_stage_needs[_stage] - balance.learned_in(player, _stage - 1)
	_reason.visible = lacking > 0
	_reason.text = "encore %d compétence%s de l'étage %s" % [
		lacking, "s" if lacking > 1 else "", SkillText.STAGES[_stage - 1]
	]
	for row: SkillRow in _rows:
		row.show_player(player, balance, lacking <= 0)
