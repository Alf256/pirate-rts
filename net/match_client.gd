class_name MatchClient
extends Node
## Lien entre l'affichage d'un joueur et l'hôte. L'affichage ne connaît que cette
## classe : que l'hôte soit local ou distant ne change rien pour lui.

signal view_received(view: PlayerView)
signal event_received(event: MatchEvent)
signal order_rejected(reason: String)
## `player_id` : celui qui a mis la partie en pause, 0 quand elle reprend.
signal pause_changed(player_id: int)


func send_order(_order: Order) -> void:
	assert(false, "À définir dans la classe dérivée")


## Arrête ou reprend la partie pour tous les joueurs.
func ask_pause(_is_paused: bool) -> void:
	assert(false, "À définir dans la classe dérivée")
