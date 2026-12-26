class_name SpecialtySheet
extends Control
## Feuille d'une spécialité, à signer d'un cachet. Le choix est définitif : le premier clic
## demande confirmation, le second signe.

signal signed(specialty: int)
## Cette feuille attend la confirmation : les autres ne l'attendent plus.
signal asked

const HOVERED: Vector2 = Vector2(1.12, 1.12)

@export var specialty: Skill.Specialty = Skill.Specialty.ECONOMIC

var _is_asking: bool = false

@onready var _seal: TextureButton = $Seal
@onready var _sign: Label = $Sign


func _ready() -> void:
	($Plate as TextureRect).texture = SkillArt.PLATES[specialty]
	($Specialty as Label).text = SkillText.SPECIALTIES[specialty]
	($Promise as Label).text = SkillText.PROMISES[specialty]
	($Examples as Label).text = "%s…" % ", ".join(
		(Skill.STAGES[specialty][0] as Array).map(
			func(skill: int) -> String: return SkillText.NAMES[skill]
		)
	)
	_seal.texture_normal = SkillArt.SEALS[specialty]
	_seal.pressed.connect(_press)
	_seal.mouse_entered.connect(func() -> void: _seal.scale = HOVERED)
	_seal.mouse_exited.connect(func() -> void: _seal.scale = Vector2.ONE)


func ask(is_asking: bool) -> void:
	_is_asking = is_asking
	_sign.text = "Cliquez encore pour signer" if is_asking else "Signer"


func _press() -> void:
	if _is_asking:
		signed.emit(specialty)
		return
	asked.emit()
	ask(true)
