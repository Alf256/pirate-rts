class_name RemoteMatchClient
extends MatchClient
## Client d'un joueur qui a rejoint l'hôte. NetSession transporte les messages.

signal order_sent(data: Dictionary)
signal pause_asked(is_paused: bool)


func send_order(order: Order) -> void:
	order_sent.emit(order.to_dict())


func ask_pause(is_paused: bool) -> void:
	pause_asked.emit(is_paused)
