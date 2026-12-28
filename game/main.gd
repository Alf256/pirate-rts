class_name Main
extends Node
## Enchaîne les écrans : accueil, salon, partie.

const HOME_SCENE: PackedScene = preload("res://ui/home_screen.tscn")
const LOBBY_SCENE: PackedScene = preload("res://ui/lobby_screen.tscn")
const MATCH_SCENE: PackedScene = preload("res://game/match_scene.tscn")
const MATCH_MENU_SCENE: PackedScene = preload("res://ui/match_menu.tscn")
const PAUSE_SCENE: PackedScene = preload("res://ui/pause_screen.tscn")
const VICTORY_SCENE: PackedScene = preload("res://ui/victory_screen.tscn")

## Présent une fois la partie terminée.
var _victory: VictoryScreen
## Camp choisi dans le salon.
var _faction: int = Lobby.NO_FACTION

@onready var _session: NetSession = $NetSession
@onready var _screen: Node = $Screen


func _ready() -> void:
	ArtStyle.load_choice()
	_session.lobby_changed.connect(_on_lobby_changed)
	_session.match_started.connect(_on_match_started)
	_session.session_ended.connect(_on_session_ended)
	_open_home("")


func _open_home(message: String) -> void:
	ArtStyle.dress_for(Lobby.NO_FACTION)
	var home: HomeScreen = HOME_SCENE.instantiate()
	home.host_requested.connect(
		func() -> void:
			var error: String = _session.host()
			if not error.is_empty():
				home.show_message(error)
	)
	home.join_requested.connect(
		func(address: String) -> void:
			var error: String = _session.join(address)
			if error.is_empty():
				home.show_connecting()
			else:
				home.show_message(error)
	)
	home.join_cancelled.connect(_session.leave)
	home.quit_requested.connect(get_tree().quit)
	_open(home)
	home.propose_address(_session.last_address)
	home.show_message(message)


func _on_lobby_changed(lobby: Lobby) -> void:
	_faction = lobby.factions.get(_session.own_peer_id(), Lobby.NO_FACTION)
	var screen := _current() as LobbyScreen
	if screen == null:
		screen = LOBBY_SCENE.instantiate()
		screen.setup(_session.is_host(), _session.own_peer_id())
		screen.faction_chosen.connect(_session.choose_faction)
		screen.target_score_changed.connect(_session.set_target_score)
		screen.trial_changed.connect(_session.set_trial)
		screen.cartoon_changed.connect(
			func(is_cartoon: bool) -> void: ArtStyle.choose(is_cartoon)
		)
		screen.computers_changed.connect(_session.set_computers)
		screen.computer_toggled.connect(_session.toggle_computer)
		screen.start_requested.connect(_session.start_match)
		screen.leave_requested.connect(_session.leave)
		_open(screen)
	screen.show_lobby(lobby)


func _on_match_started(client: MatchClient) -> void:
	ArtStyle.dress_for(_faction)
	var scene: MatchScene = MATCH_SCENE.instantiate()
	scene.setup(client, CaribbeanMap.create())
	var menu: MatchMenu = MATCH_MENU_SCENE.instantiate()
	menu.leave_requested.connect(_session.leave)
	client.view_received.connect(menu.show_view)
	scene.add_child(menu)
	var pause: PauseScreen = PAUSE_SCENE.instantiate()
	pause.setup(client)
	scene.add_child(pause)
	client.event_received.connect(
		func(event: MatchEvent) -> void:
			if event.type == VictorySystem.MATCH_OVER:
				_open_victory(scene, event)
	)
	_open(scene)


func _open_victory(scene: MatchScene, event: MatchEvent) -> void:
	_victory = VICTORY_SCENE.instantiate()
	_victory.leave_requested.connect(_session.leave)
	scene.add_child(_victory)
	_victory.show_result(event)


## Si l'hôte part après la fin, chacun garde le classement jusqu'à ce qu'il parte.
func _on_session_ended(reason: String) -> void:
	if is_instance_valid(_victory) and not reason.is_empty():
		return
	_open_home(reason)


func _open(screen: Node) -> void:
	var previous: Node = _current()
	if previous != null:
		_screen.remove_child(previous)
		previous.queue_free()
	_screen.add_child(screen)


func _current() -> Node:
	return _screen.get_child(0) if _screen.get_child_count() > 0 else null
