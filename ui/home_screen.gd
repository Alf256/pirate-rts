class_name HomeScreen
extends Control

signal host_requested
signal join_requested(address: String)
signal join_cancelled

@onready var _host_button: Button = %HostButton
@onready var _join_button: Button = %JoinButton
@onready var _cancel_button: Button = %CancelButton
@onready var _address: LineEdit = %Address
@onready var _message: Label = %Message


func _ready() -> void:
	%Version.text = "Version %s" % GameVersion.current()
	_host_button.pressed.connect(host_requested.emit)
	_join_button.pressed.connect(_request_join)
	_address.text_submitted.connect(func(_text: String) -> void: _request_join())
	_cancel_button.pressed.connect(join_cancelled.emit)
	show_message("")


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
