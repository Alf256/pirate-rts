class_name AnchorSystem
extends GameSystem
## Près d'une côte, un navire jette l'ancre sur ordre de son joueur, jamais tout seul. À
## l'ancre, son pont stable aide ses canons. Pour repartir, il doit d'abord la lever :
## MovementSystem l'attend. Un ordre de départ la fait lever sans autre ordre.

const DROP: StringName = &"drop_anchor"
const WEIGH: StringName = &"weigh_anchor"


static func drop_order(ship_ids: Array[int]) -> Order:
	return Order.create(DROP, ship_ids)


static func weigh_order(ship_ids: Array[int]) -> Order:
	return Order.create(WEIGH, ship_ids)


static func is_near_coast(map: SeaMap, balance: Balance, place: Vector2) -> bool:
	return (
		not map.islands.is_empty()
		and map.closest_coast_point(place).distance_to(place) <= balance.anchor_range
	)


func order_types() -> Array[StringName]:
	return [DROP, WEIGH]


func rejection_for(state: Match, _player_id: int, order: Order) -> String:
	if order.ship_ids.is_empty():
		return "Aucun navire sélectionné"
	var refusal: String = ""
	for ship_id: int in order.ship_ids:
		refusal = _refusal(state, state.ships[ship_id], order.type)
		if refusal.is_empty():
			return ""
	return refusal


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	for ship_id: int in order.ship_ids:
		var ship: Ship = state.ships[ship_id]
		if not _refusal(state, ship, order.type).is_empty():
			continue
		ship.is_anchoring = order.type == DROP
		if ship.is_anchoring:
			ship.cancel_orders()


func tick(state: Match, delta: float) -> void:
	var balance: Balance = state.balance
	for ship: Ship in state.ships.values():
		if ship.has_destination or ship.is_raft:
			ship.is_anchoring = false
		if ship.is_raft:
			ship.anchor = 0.0
		elif ship.is_anchoring:
			ship.anchor = minf(ship.anchor + delta / balance.anchor_drop_time, 1.0)
		else:
			ship.anchor = maxf(ship.anchor - delta / balance.anchor_weigh_time, 0.0)


func _refusal(state: Match, ship: Ship, type: StringName) -> String:
	if type == WEIGH:
		return "" if ship.is_anchoring else "L'ancre est déjà levée"
	if ship.is_raft:
		return "Un radeau n'a pas d'ancre"
	if ship.is_fishing_boat():
		return "Une barque de pêche n'a pas d'ancre"
	if ship.is_anchoring:
		return "Ce navire est déjà à l'ancre"
	if ship.launching != null:
		return "Ce navire n'est pas encore à flot"
	if ship.flensing != null:
		return "Ce navire dépèce une baleine"
	if is_near_coast(state.map, state.balance, ship.position):
		return ""
	return "Trop loin d'une côte pour jeter l'ancre : approchez à moins de %d unités" % roundi(
		state.balance.anchor_range
	)
