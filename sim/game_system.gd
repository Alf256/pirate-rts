class_name GameSystem
extends RefCounted
## Une règle du jeu. Pour en ajouter une : un fichier dans `sim/systems/` et une
## ligne dans SystemRegistry.


## Prépare l'état au début de la partie.
func setup(_state: Match, _config: MatchConfig) -> void:
	pass


## Types d'ordres traités par ce système. Un type appartient à un seul système.
func order_types() -> Array[StringName]:
	return []


## Raison du refus à montrer au joueur, ou "" si l'ordre est valable.
## Simulation a déjà vérifié que les navires cités appartiennent au joueur.
func rejection_for(_state: Match, _player_id: int, _order: Order) -> String:
	return ""


func apply_order(_state: Match, _player_id: int, _order: Order) -> void:
	pass


func tick(_state: Match, _delta: float) -> void:
	pass
