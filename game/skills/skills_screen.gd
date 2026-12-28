class_name SkillsScreen
extends Control
## Le bouton du livre de bord et ce qu'il ouvre, comme la touche K : les feuilles à signer
## tant que le joueur n'a pas de spécialité, puis l'arbre de ses compétences. La partie
## continue derrière.

signal order_given(order: Order)

const KEY: Key = KEY_K

## Les feuilles ne s'ouvrent d'elles-mêmes qu'une fois.
var is_proposed: bool = false

var _player: Player

@onready var _button: SkillsButton = $SkillsButton
@onready var _choice: SpecialtyChoice = $SpecialtyChoice
@onready var _tree: SkillTree = $SkillTree


func _ready() -> void:
	_button.pressed.connect(toggle)
	for page: Control in [_choice, _tree]:
		page.connect(&"order_given", order_given.emit)
		page.connect(&"closed", close)


func show_view(view: PlayerView) -> void:
	_player = view.players[view.player_id]
	# Un camp sans spécialité n'a pas de livre de bord.
	visible = not Skill.SPECIALTIES[_player.faction].is_empty()
	if not visible:
		return
	var balance: Balance = view.balance()
	_button.show_player(_player)
	_choice.show_faction(_player.faction, balance)
	_tree.show_player(_player, balance)
	if _has_specialty():
		if _choice.visible:
			# Il vient de signer : son livre s'ouvre.
			_choice.hide()
			_tree.show()
	elif not is_proposed:
		_choice.show()
	is_proposed = true


func is_open() -> bool:
	return _choice.visible or _tree.visible


func toggle() -> void:
	if is_open():
		close()
	elif _player != null and visible:
		(_tree if _has_specialty() else _choice).show()


func close() -> void:
	_choice.hide()
	_tree.hide()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if (key.keycode == KEY and visible) or (is_open() and key.is_action(&"ui_cancel")):
		toggle()
		get_viewport().set_input_as_handled()


func _has_specialty() -> bool:
	return _player.specialty != Skill.Specialty.NONE
