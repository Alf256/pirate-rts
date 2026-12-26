class_name LightSystem
extends GameSystem
## Le phare et le feu de port brûlent chacun 1 huile par nuit, prise au crépuscule dans le
## stock de leur port, le phare d'abord. Sans huile, ils s'éteignent, et se rallument dès
## qu'il en arrive. De jour, il n'en faut pas. Des colons bâtissent le feu de port.

## La cible est l'unité de colons.
const BUILD_HARBOUR_LIGHT: StringName = &"build_harbour_light"

## Envoyé au propriétaire quand une lumière s'éteint : `lighthouse` et `harbour_light`
## disent lesquelles.
const WENT_OUT: StringName = &"light_went_out"


static func harbour_light_order(settlers_id: int) -> Order:
	return Order.create(BUILD_HARBOUR_LIGHT, [], Vector2.ZERO, settlers_id)


## Huile qu'un port pirate garde au lieu de la revendre.
static func oil_kept(balance: Balance, port: Port) -> int:
	return balance.light_oil_kept if Lighthouse.is_in(port) or port.has_harbour_light else 0


func order_types() -> Array[StringName]:
	return [BUILD_HARBOUR_LIGHT]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	var settlers: Settlers = state.settlers.get(order.target_id)
	if settlers == null or settlers.owner_id != player_id:
		return "Ces colons ne sont pas à vous"
	if settlers.is_building():
		return "Ces colons travaillent déjà"
	var port: Port = state.ports[settlers.port_id]
	if port.has_harbour_light:
		return "Ce port a déjà son feu"
	if port.level < state.balance.harbour_light_level:
		return "Il faut un port de niveau %d" % state.balance.harbour_light_level
	if UpgradeSystem.is_under_way(state.settlers_of(port), port.position):
		return "Des colons y travaillent déjà"
	return Cost.refusal(state.balance, state.ports_of(player_id), _cost(state, player_id))


func apply_order(state: Match, player_id: int, order: Order) -> void:
	var settlers: Settlers = state.settlers[order.target_id]
	var port: Port = state.ports[settlers.port_id]
	Cost.pay(state.balance, state.ports_of(player_id, port.id), _cost(state, player_id))
	settlers.is_lighting = true
	settlers.building_place = port.position
	settlers.building_time_left = state.balance.work_time_of(player_id, state.balance.building_time)
	settlers.turn_back()


func tick(state: Match, delta: float) -> void:
	for settlers: Settlers in state.settlers.values():
		if settlers.is_lighting and not settlers.is_away() and (
			BuildingSystem.work(state, settlers, delta)
		):
			state.ports[settlers.port_id].has_harbour_light = true
			settlers.is_lighting = false
	var is_night: bool = DayCycle.night_share(state.balance, state.time) > 0.0
	for port: Port in state.ports.values():
		_burn(state, port, is_night)


func _burn(state: Match, port: Port, is_night: bool) -> void:
	var was_light_out: bool = port.is_light_out
	var was_harbour_light_out: bool = port.is_harbour_light_out
	port.is_light_fed = _is_fed(port, is_night and Lighthouse.is_in(port), port.is_light_fed)
	port.is_light_out = is_night and Lighthouse.is_in(port) and not port.is_light_fed
	port.is_harbour_light_fed = _is_fed(
		port, is_night and port.has_harbour_light, port.is_harbour_light_fed
	)
	port.is_harbour_light_out = (
		is_night and port.has_harbour_light and not port.is_harbour_light_fed
	)
	var lighthouse: bool = port.is_light_out and not was_light_out
	var harbour_light: bool = port.is_harbour_light_out and not was_harbour_light_out
	if lighthouse or harbour_light:
		state.emit_event(MatchEvent.create(
			WENT_OUT, {"lighthouse": lighthouse, "harbour_light": harbour_light}
		), [port.owner_id])


## Vrai si cette lumière a son huile pour la nuit. Elle la prend une seule fois.
func _is_fed(port: Port, is_needed: bool, was_fed: bool) -> bool:
	if not is_needed or was_fed:
		return is_needed
	if port.stock_of(Goods.WHALE_OIL) == 0:
		return false
	port.take_goods(Goods.WHALE_OIL)
	return true


func _cost(state: Match, player_id: int) -> Dictionary[int, int]:
	return Cost.for_faction(state.balance.harbour_light_cost, state.players[player_id].faction)
