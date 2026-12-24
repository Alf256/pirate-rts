class_name MatchHost
extends Node
## Fait tourner la simulation et distribue à chaque joueur sa vue. Les ordres et
## les vues circulent en dictionnaires, le format envoyé sur le réseau.

signal view_ready(player_id: int, data: Dictionary)
signal event_ready(player_id: int, data: Dictionary)

var _simulation: Simulation


func _init(simulation: Simulation) -> void:
	_simulation = simulation


func _ready() -> void:
	_publish()


func _physics_process(delta: float) -> void:
	if _simulation.advance(delta) > 0:
		_publish()


## Renvoie "" si l'ordre est accepté, sinon la raison du refus.
func receive_order(player_id: int, data: Dictionary) -> String:
	return _simulation.submit(player_id, Order.from_dict(data))


func is_over() -> bool:
	return _simulation.is_over()


func set_absent(player_id: int, absent: bool) -> void:
	_simulation.set_absent(player_id, absent)


func _publish() -> void:
	for player_id: int in _simulation.player_ids():
		view_ready.emit(player_id, _simulation.view_for(player_id).to_dict())
		for event: MatchEvent in _simulation.take_events(player_id):
			event_ready.emit(player_id, event.to_dict())
