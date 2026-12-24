class_name RemoteMatchClient
extends MatchClient
## Client d'un joueur qui a rejoint l'hôte. NetSession transporte les messages.

signal order_sent(data: Dictionary)


func send_order(order: Order) -> void:
	order_sent.emit(order.to_dict())
