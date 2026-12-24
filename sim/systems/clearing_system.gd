class_name ClearingSystem
extends GameSystem
## Une unité de colons coupe les arbres autour de son port, au lieu de récolter.
## Elle termine d'abord son trajet. Le port y gagne du bois et un terrain à bâtir.

const CLEAR: StringName = &"clear_land"

## Absorbe les arrondis du compte à rebours.
const TIME_MARGIN: float = 0.001


static func clear_order(settlers_id: int) -> Order:
	return Order.create(CLEAR, [], Vector2.ZERO, settlers_id)


func order_types() -> Array[StringName]:
	return [CLEAR]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	var settlers: Settlers = state.settlers.get(order.target_id)
	if settlers == null or settlers.owner_id != player_id:
		return "Ces colons ne sont pas à vous"
	if settlers.is_busy():
		return "Ces colons travaillent déjà"
	var port: Port = state.ports[settlers.port_id]
	if not port.has_land_to_clear(state.settlers_of(port), state.balance):
		return "Il n'y a plus rien à défricher ici"
	return ""


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	state.settlers[order.target_id].clearing_time_left = state.balance.clearing_time


func tick(state: Match, delta: float) -> void:
	for settlers: Settlers in state.settlers.values():
		if not settlers.is_clearing() or settlers.is_travelling():
			continue
		settlers.clearing_time_left -= delta
		if settlers.clearing_time_left <= TIME_MARGIN:
			settlers.clearing_time_left = 0.0
			_finish(state, state.ports[settlers.port_id])


## Le bois qui ne tient pas dans le stock est perdu.
func _finish(state: Match, port: Port) -> void:
	port.cleared_plots += 1
	for _log: int in state.balance.clearing_wood:
		if port.stock_of(Goods.WOOD) < port.stockpile_limit(state.balance):
			port.add_goods(Goods.WOOD)
