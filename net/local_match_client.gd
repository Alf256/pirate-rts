class_name LocalMatchClient
extends MatchClient
## Client du joueur assis devant la machine hôte.

var _host: MatchHost
var _player_id: int


func _init(host: MatchHost, player_id: int) -> void:
	_host = host
	_player_id = player_id
	_host.view_ready.connect(_on_view_ready)
	_host.event_ready.connect(_on_event_ready)


func send_order(order: Order) -> void:
	var rejection: String = _host.receive_order(_player_id, order.to_dict())
	if not rejection.is_empty():
		order_rejected.emit(rejection)


func _on_view_ready(player_id: int, data: Dictionary) -> void:
	if player_id == _player_id:
		view_received.emit(PlayerView.from_dict(data))


func _on_event_ready(player_id: int, data: Dictionary) -> void:
	if player_id == _player_id:
		event_received.emit(MatchEvent.from_dict(data))
