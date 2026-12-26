class_name SpecialtySheet
extends Control
## Feuille d'une spécialité, à signer d'un cachet. Le choix est définitif : le premier clic
## demande confirmation, le second signe.

signal signed(specialty: int)
## Cette feuille attend la confirmation : les autres ne l'attendent plus.
signal asked

const HOVERED: Vector2 = Vector2(1.12, 1.12)
const TITLE_SIZE: int = 36
## Largeur du papier où tient le titre.
const TITLE_WIDTH: float = 320.0

var specialty: int = Skill.Specialty.NONE

var _is_asking: bool = false

@onready var _seal: TextureButton = $Seal
@onready var _sign: Label = $Sign


func _ready() -> void:
	_seal.pressed.connect(_press)
	_seal.mouse_entered.connect(func() -> void: _seal.scale = HOVERED)
	_seal.mouse_exited.connect(func() -> void: _seal.scale = Vector2.ONE)


func show_specialty(p_specialty: int, balance: Balance) -> void:
	if p_specialty == specialty:
		return
	specialty = p_specialty
	($Plate as TextureRect).texture = SkillArt.PLATES[specialty]
	_write_title(SkillText.SPECIALTIES[specialty])
	($Promise as Label).text = SkillText.PROMISES[specialty]
	($Examples as Label).text = "%s…" % ", ".join(balance.skills_in(specialty, 0).map(
		func(skill: Skill) -> String: return skill.title
	))
	_seal.texture_normal = SkillArt.SEALS[specialty]


func ask(is_asking: bool) -> void:
	_is_asking = is_asking
	_sign.text = "Cliquez encore pour signer" if is_asking else "Signer"


## Un titre long s'écrit plus petit.
func _write_title(title: String) -> void:
	var label: Label = $Specialty
	label.text = title
	var width: float = label.get_theme_font(&"font").get_string_size(
		title, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE
	).x
	label.add_theme_font_size_override(
		&"font_size", floori(TITLE_SIZE * minf(1.0, TITLE_WIDTH / width))
	)


func _press() -> void:
	if _is_asking:
		signed.emit(specialty)
		return
	asked.emit()
	ask(true)
