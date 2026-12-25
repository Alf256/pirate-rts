class_name AbilitySystem
extends GameSystem
## Capacité unique de chaque type de navire, déclenchée par le joueur. Ce système tient
## le temps ; l'effet s'applique là où il compte : virage et vitesse dans
## MovementSystem, dégâts reçus dans `Ship.damage_taken`.

const USE: StringName = &"use_ability"

const RELOAD_MARGIN: float = 0.001


static func use_order(ship_ids: Array[int]) -> Order:
	return Order.create(USE, ship_ids)


static func is_ready(ship: Ship) -> bool:
	return not ship.is_raft and ship.ability_reload <= RELOAD_MARGIN


func order_types() -> Array[StringName]:
	return [USE]


func rejection_for(state: Match, _player_id: int, order: Order) -> String:
	if order.ship_ids.is_empty():
		return "Aucun navire sélectionné"
	for ship_id: int in order.ship_ids:
		if is_ready(state.ships[ship_id]):
			return ""
	if state.ships[order.ship_ids[0]].is_raft:
		return "Un radeau n'a pas de capacité"
	return "Capacité en recharge"


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	for ship_id: int in order.ship_ids:
		var ship: Ship = state.ships[ship_id]
		if is_ready(ship):
			ship.ability_left = state.balance.ship_stats[ship.type].ability_time
			ship.ability_reload = state.balance.ship_stats[ship.type].ability_reload_time


func tick(state: Match, delta: float) -> void:
	for ship: Ship in state.ships.values():
		ship.ability_left = maxf(ship.ability_left - delta, 0.0)
		ship.ability_reload = maxf(ship.ability_reload - delta, 0.0)
