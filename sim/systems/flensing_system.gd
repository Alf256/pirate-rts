class_name FlensingSystem
extends GameSystem
## Une baleine prise est amarrée au baleinier, qui ne bouge plus tant qu'on la dépèce. Les
## cargaisons montent une par une. Il peut couper les amarres : il garde ce qui est à bord.

const CUT: StringName = &"cut_carcass"

## Envoyé au propriétaire, à la fin ou quand les amarres sont coupées.
const FINISHED: StringName = &"flensing_finished"


static func cut_order(ship_ids: Array[int]) -> Order:
	return Order.create(CUT, ship_ids)


func order_types() -> Array[StringName]:
	return [CUT]


func rejection_for(state: Match, _player_id: int, order: Order) -> String:
	if order.ship_ids.any(func(id: int) -> bool: return state.ships[id].flensing != null):
		return ""
	return "Aucune baleine amarrée"


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	for ship_id: int in order.ship_ids:
		if state.ships[ship_id].flensing != null:
			_finish(state, state.ships[ship_id])


func tick(state: Match, delta: float) -> void:
	for ship: Ship in state.ships.values():
		if ship.flensing != null:
			_flense(state, ship, delta)


## Ce qui ne tient pas dans la cale est perdu.
func _flense(state: Match, ship: Ship, delta: float) -> void:
	var flensing: Flensing = ship.flensing
	flensing.elapsed += delta
	# La marge absorbe les arrondis du compte.
	var is_done: bool = flensing.elapsed >= flensing.time - 0.001
	var due: int = flensing.goods_count if is_done else floori(
		flensing.goods_count * flensing.elapsed / flensing.time
	)
	while flensing.goods_count - flensing.goods.size() < due:
		var goods: int = flensing.goods.pop_front()
		if ship.room_for(state.balance, goods) > 0:
			ship.hold.append(goods)
			flensing.taken.append(goods)
		else:
			flensing.lost_count += 1
	if is_done:
		_finish(state, ship)


func _finish(state: Match, ship: Ship) -> void:
	var flensing: Flensing = ship.flensing
	ship.flensing = null
	state.emit_event(MatchEvent.create(FINISHED, {
		"oil": flensing.taken.count(Goods.WHALE_OIL), "food": flensing.taken.count(Goods.FOOD),
		"lost": flensing.lost_count + flensing.goods.size(),
	}), [ship.owner_id])
