class_name FireStanceSystem
extends GameSystem
## Ordres qui règlent l'attitude de tir d'un navire et commandent sa bordée. BroadsideSystem
## les suit au pas même. Aucun n'interrompt ce que fait le navire.

const SET: StringName = &"set_fire_stance"
const FIRE: StringName = &"fire_broadside"


static func set_order(ship_ids: Array[int], stance: int) -> Order:
	var order: Order = Order.create(SET, ship_ids)
	order.text = FireStance.KEYS[stance]
	return order


static func fire_order(ship_ids: Array[int]) -> Order:
	return Order.create(FIRE, ship_ids)


func order_types() -> Array[StringName]:
	return [SET, FIRE]


func rejection_for(state: Match, _player_id: int, order: Order) -> String:
	if order.ship_ids.is_empty():
		return "Aucun navire sélectionné"
	if order.type == SET:
		return "" if order.text in FireStance.KEYS else "Attitude de tir inconnue"
	var ships: Array[Ship] = _commanded(state, order)
	if ships.is_empty():
		return "Aucun navire n'attend votre commandement"
	var refusal: String = AttackSystem.unarmed_refusal(ships)
	if not refusal.is_empty():
		return refusal
	if ships.any(func(ship: Ship) -> bool: 
		return BroadsideSystem.can_fire(state, ship) or BombardSystem.can_fire(state, ship)
	):
		return ""
	if ships.any(func(ship: Ship) -> bool: 
		return BroadsideSystem.has_target(state, ship) or BombardSystem.has_target(state, ship)
	):
		return "Canons en recharge"
	return "Aucune cible à portée"


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	if order.type == SET:
		for ship_id: int in order.ship_ids:
			state.ships[ship_id].fire_stance = FireStance.KEYS.find(order.text)
			state.ships[ship_id].is_fire_ordered = false
		return
	for ship: Ship in _commanded(state, order):
		ship.is_fire_ordered = true


func _commanded(state: Match, order: Order) -> Array[Ship]:
	var ships: Array[Ship] = []
	for ship_id: int in order.ship_ids:
		if state.ships[ship_id].fire_stance == FireStance.ON_COMMAND:
			ships.append(state.ships[ship_id])
	return ships
