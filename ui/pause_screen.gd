class_name PauseScreen
extends CanvasLayer
## Pause de la partie : une touche l'arrête et la reprend, pour tous les joueurs. Le décor
## se fige ; les nœuds de `MatchScene` qui servent à regarder la carte continuent.

const KEY: Key = KEY_F3

var _client: MatchClient
var _view: PlayerView
## 0 si la partie avance.
var _paused_by: int = 0


## À appeler avant d'ajouter la scène à l'arbre.
func setup(client: MatchClient) -> void:
	_client = client
	_client.pause_changed.connect(_on_pause_changed)
	_client.view_received.connect(_on_view_received)


func _ready() -> void:
	_refresh()


func _exit_tree() -> void:
	get_tree().paused = false


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key.keycode == KEY and key.pressed and not key.echo:
		get_viewport().set_input_as_handled()
		_client.ask_pause(_paused_by == 0)


func _on_pause_changed(player_id: int) -> void:
	_paused_by = player_id
	get_tree().paused = player_id != 0
	_refresh()


func _on_view_received(view: PlayerView) -> void:
	var is_first: bool = _view == null
	_view = view
	if is_first:
		_refresh()


func _refresh() -> void:
	visible = _paused_by != 0
	if not visible or _view == null:
		return
	var player: Player = _view.players[_paused_by]
	%Author.text = (
		"Vous avez arrêté la partie." if _paused_by == _view.player_id
		else "Le joueur %d (%s) a arrêté la partie."
		% [_paused_by, FactionNames.PLURAL[player.faction]]
	)
