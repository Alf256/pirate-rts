class_name Convoy
extends RefCounted
## Navires sans joueur envoyés pour une quête maritime : un convoi et son escorte, ou un
## galion et les corsaires qui le guettent. Connu de l'hôte seul.

var id: int
var quest_id: int
var player_id: int
## INTERCEPT ou ESCORT.
var goal: QuestKind.Goal
## Navires marchands, dans l'ordre de la file. Le premier mène.
var merchant_ids: Array[int] = []
var escort_ids: Array[int] = []
var corsair_ids: Array[int] = []
## Là où il quitte la carte.
var exit: Vector2
## Le galion est arrivé au port : il repart.
var has_landed: bool = false
## Joueurs contre qui chaque camp de `Neutral` se défend.
var foes: Dictionary[int, Array] = {}


func is_foe(side: int, p_player_id: int) -> bool:
	return p_player_id in foes.get(side, [])


func add_foe(side: int, p_player_id: int) -> void:
	if not is_foe(side, p_player_id):
		foes.get_or_add(side, []).append(p_player_id)


func forget(ship_id: int) -> void:
	merchant_ids.erase(ship_id)
	escort_ids.erase(ship_id)
	corsair_ids.erase(ship_id)


func is_empty() -> bool:
	return merchant_ids.is_empty() and escort_ids.is_empty() and corsair_ids.is_empty()
