class_name LobbyScreen
extends Control

signal faction_chosen(faction: int)
signal target_score_changed(score: int)
signal trial_changed(is_trial: bool)
signal cartoon_changed(is_cartoon: bool)
## Partie avec ou sans adversaires de l'ordinateur.
signal computers_changed(are_wanted: bool)
## L'hôte ajoute ou enlève l'adversaire de l'ordinateur de ce camp.
signal computer_toggled(faction: int)
signal start_requested
signal leave_requested

var _is_host: bool
var _own_peer_id: int
var _faction_buttons: Dictionary[int, Button] = {}
var _computer_buttons: Dictionary[int, Button] = {}

@onready var _addresses: Label = %Addresses
@onready var _factions: HBoxContainer = %Factions
@onready var _computers: HBoxContainer = %Computers
@onready var _with_computers: CheckBox = %WithComputers
@onready var _players: Label = %Players
@onready var _target_score: SpinBox = %TargetScore
@onready var _trial: CheckBox = %Trial
@onready var _cartoon: CheckBox = %Cartoon
@onready var _start_button: Button = %StartButton
@onready var _status: Label = %Status


## À appeler avant d'ajouter l'écran à l'arbre.
func setup(is_host: bool, own_peer_id: int) -> void:
	_is_host = is_host
	_own_peer_id = own_peer_id


func _ready() -> void:
	for faction: int in Lobby.FACTIONS:
		_faction_buttons[faction] = _add_button(_factions, faction, faction_chosen)
	for faction: int in Lobby.COMPUTER_FACTIONS:
		_computer_buttons[faction] = _add_button(_computers, faction, computer_toggled)
	_with_computers.disabled = not _is_host
	_with_computers.toggled.connect(computers_changed.emit)
	_target_score.min_value = Lobby.MIN_TARGET_SCORE
	_target_score.max_value = Lobby.MAX_TARGET_SCORE
	_target_score.editable = _is_host
	_target_score.value_changed.connect(
		func(value: float) -> void: target_score_changed.emit(int(value))
	)
	_trial.disabled = not _is_host
	_trial.toggled.connect(trial_changed.emit)
	_cartoon.toggled.connect(cartoon_changed.emit)
	_start_button.visible = _is_host
	_start_button.pressed.connect(start_requested.emit)
	%LeaveButton.pressed.connect(leave_requested.emit)
	_addresses.visible = _is_host
	_addresses.text = "Adresse à donner aux autres : %s" % " ou ".join(_local_addresses())


func _add_button(row: HBoxContainer, faction: int, pressed: Signal) -> Button:
	var button := Button.new()
	button.text = FactionNames.PLURAL[faction]
	button.toggle_mode = true
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(pressed.emit.bind(faction))
	row.add_child(button)
	return button


func show_lobby(lobby: Lobby) -> void:
	for faction: int in _faction_buttons:
		var button: Button = _faction_buttons[faction]
		button.disabled = not lobby.can_choose(_own_peer_id, faction)
		button.set_pressed_no_signal(lobby.factions.get(_own_peer_id) == faction)
	for faction: int in _computer_buttons:
		var computer: Button = _computer_buttons[faction]
		computer.disabled = not lobby.can_toggle_computer(faction)
		computer.set_pressed_no_signal(lobby.has_computer(faction))
	_with_computers.set_pressed_no_signal(lobby.has_computers())
	_with_computers.disabled = not _is_host or (lobby.is_full() and not lobby.has_computers())
	_computers.visible = _is_host and lobby.has_computers()
	var lines: PackedStringArray = []
	for peer_id: int in lobby.factions:
		lines.append(_describe(lobby, peer_id))
	_players.text = "\n".join(lines)
	_target_score.set_value_no_signal(lobby.target_score)
	_trial.set_pressed_no_signal(lobby.is_trial)
	var is_offered: bool = ArtStyle.is_offered_to(lobby.factions.get(_own_peer_id, Lobby.NO_FACTION))
	_cartoon.disabled = not is_offered
	_cartoon.set_pressed_no_signal(is_offered and ArtStyle.is_wanted)
	_start_button.disabled = not lobby.can_start()
	if not lobby.can_start():
		_status.text = "Chaque joueur doit choisir sa civilisation."
	elif _is_host:
		_status.text = "Tout le monde est prêt."
	else:
		_status.text = "En attente du lancement par l'hôte."


func _describe(lobby: Lobby, peer_id: int) -> String:
	var faction: int = lobby.factions[peer_id]
	if Lobby.is_computer(peer_id):
		return "Joueur %d, l'ordinateur : %s" % [lobby.player_id_of(peer_id), FactionNames.PLURAL[faction]]
	return "Joueur %d%s%s : %s" % [
		lobby.player_id_of(peer_id),
		", hôte" if peer_id == NetSession.HOST_PEER else "",
		" (vous)" if peer_id == _own_peer_id else "",
		"choisit…" if faction == Lobby.NO_FACTION else FactionNames.PLURAL[faction],
	]


## Tailscale attribue des adresses de 100.64.0.0 à 100.127.255.255. S'il y en a
## une, c'est la seule utile aux amis.
func _local_addresses() -> PackedStringArray:
	var others: PackedStringArray = []
	for address: String in IP.get_local_addresses():
		if address.contains(":") or address.begins_with("127."):
			continue
		var second: int = address.get_slice(".", 1).to_int()
		if address.begins_with("100.") and second >= 64 and second <= 127:
			return [address]
		others.append(address)
	return others
