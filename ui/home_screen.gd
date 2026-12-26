class_name HomeScreen
extends Control
## Écran de lancement : sur la table du capitaine, un parchemin porte le titre, les menus
## et un dessin à l'encre qui bouge. Ce dessin montre le décor de `TitleScene`.

signal host_requested
signal join_requested(address: String)
signal join_cancelled
signal quit_requested

## Fondus : du fond de l'image de démarrage vers la table, puis le dessin, puis les menus.
const VEIL_TIME: float = 1.4
const TITLE_DELAY: float = 0.5
const MENU_DELAY: float = 0.8
const FADE_TIME: float = 0.8

@onready var _host_button: Button = %HostButton
@onready var _join_button: Button = %JoinButton
@onready var _cancel_button: Button = %CancelButton
@onready var _address: LineEdit = %Address
@onready var _message: Label = %Message


func _ready() -> void:
	(%Drawing as TextureRect).texture = ($Model as SubViewport).get_texture()
	%Version.text = "Version %s" % GameVersion.current()
	_host_button.pressed.connect(host_requested.emit)
	_join_button.pressed.connect(_request_join)
	_address.text_submitted.connect(func(_text: String) -> void: _request_join())
	_cancel_button.pressed.connect(join_cancelled.emit)
	(%QuitButton as Button).pressed.connect(quit_requested.emit)
	show_message("")
	_appear()


func propose_address(address: String) -> void:
	_address.text = address


## Remet l'écran en état de choisir, avec un message éventuel.
func show_message(text: String) -> void:
	_message.text = text
	_set_connecting(false)


func show_connecting() -> void:
	_message.text = "Connexion en cours…"
	_set_connecting(true)


func _set_connecting(connecting: bool) -> void:
	_host_button.disabled = connecting
	_join_button.disabled = connecting
	_address.editable = not connecting
	_cancel_button.visible = connecting


func _request_join() -> void:
	join_requested.emit(_address.text.strip_edges())


## Les boutons répondent dès le début, même pendant les fondus.
func _appear() -> void:
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(%Veil, ^"modulate:a", 0.0, VEIL_TIME).from(1.0)
	tween.tween_property(%Heading, ^"modulate:a", 1.0, FADE_TIME).from(0.0).set_delay(TITLE_DELAY)
	tween.tween_property(%Menu, ^"modulate:a", 1.0, FADE_TIME).from(0.0).set_delay(MENU_DELAY)
