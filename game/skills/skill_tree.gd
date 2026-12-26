class_name SkillTree
extends Control
## Le livre de bord ouvert : à gauche la scène de la spécialité et les points qui restent, à
## droite les compétences à acquérir.

signal order_given(order: Order)
signal closed

const STAGE_SCENE: PackedScene = preload("res://game/skills/skill_stage.tscn")

var _specialty: int = Skill.Specialty.NONE
var _stages: Array[SkillStage] = []

@onready var _captain: Label = $Desk/Board/Captain
@onready var _plate: TextureRect = $Desk/Board/Plate
@onready var _points: Label = $Desk/Board/Points
@onready var _page: VBoxContainer = $Desk/Board/Page


func _ready() -> void:
	($Desk/Board/Close as Button).pressed.connect(closed.emit)


func show_player(player: Player, balance: Balance) -> void:
	if player.specialty == Skill.Specialty.NONE:
		return
	if player.specialty != _specialty:
		_write(player.specialty, balance)
	_points.text = (
		"Il me reste %s." % SkillText.price(player.skill_points)
		if player.skill_points > 0 else "Plus aucun PC à dépenser."
	)
	for stage: SkillStage in _stages:
		stage.show_player(player, balance)


func _write(specialty: int, balance: Balance) -> void:
	_specialty = specialty
	_captain.text = SkillText.CAPTAINS[specialty]
	_plate.texture = SkillArt.PLATES[specialty]
	for stage: SkillStage in _stages:
		stage.queue_free()
	_stages.clear()
	for index: int in Skill.STAGES[specialty].size():
		var stage: SkillStage = STAGE_SCENE.instantiate()
		_page.add_child(stage)
		stage.setup(specialty, index, balance)
		stage.order_given.connect(order_given.emit)
		_stages.append(stage)
