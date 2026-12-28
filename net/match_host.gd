class_name MatchHost
extends Node
## Fait tourner la simulation et distribue à chaque joueur sa vue. Les ordres et
## les vues circulent en dictionnaires, le format envoyé sur le réseau.

signal view_ready(player_id: int, data: Dictionary)
signal event_ready(player_id: int, data: Dictionary)
## `player_id` : celui qui a mis la partie en pause, 0 quand elle reprend.
signal pause_changed(player_id: int)

## Pendant une pause, les vues repartent quand même : l'une d'elles peut se perdre, et un
## joueur qui revient n'en a encore aucune.
const PAUSED_VIEW_GAP: float = 1.0

var _simulation: Simulation
var _paused_by: int = 0
var _since_view: float = 0.0


func _init(simulation: Simulation) -> void:
	_simulation = simulation


func _ready() -> void:
	_publish()


func _physics_process(delta: float) -> void:
	if _paused_by != 0:
		_since_view += delta
		if _since_view >= PAUSED_VIEW_GAP:
			_since_view = 0.0
			_publish()
		return
	if _simulation.advance(delta) > 0:
		_publish()


## Renvoie "" si l'ordre est accepté, sinon la raison du refus.
func receive_order(player_id: int, data: Dictionary) -> String:
	if _paused_by != 0:
		return "La partie est en pause : F3 pour reprendre"
	return _simulation.submit(player_id, Order.from_dict(data))


## Arrête ou reprend la partie pour tous. Demander deux fois la même chose ne change rien.
func set_paused(player_id: int, is_paused: bool) -> void:
	if _simulation.is_over() or is_paused == (_paused_by != 0):
		return
	_paused_by = player_id if is_paused else 0
	pause_changed.emit(_paused_by)


## 0 si la partie avance.
func paused_by() -> int:
	return _paused_by


func is_over() -> bool:
	return _simulation.is_over()


func set_absent(player_id: int, absent: bool) -> void:
	_simulation.set_absent(player_id, absent)


func _publish() -> void:
	for player_id: int in _simulation.player_ids():
		view_ready.emit(player_id, _simulation.view_for(player_id).to_dict())
		for event: MatchEvent in _simulation.take_events(player_id):
			event_ready.emit(player_id, event.to_dict())
