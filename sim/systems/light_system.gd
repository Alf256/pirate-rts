class_name LightSystem
extends GameSystem
## Le phare et le feu de port brûlent chacun 1 huile par nuit, prise au crépuscule dans le
## stock de leur port, le phare d'abord. Sans huile, ils s'éteignent, et se rallument dès
## qu'il en arrive. De jour, il n'en faut pas. Le feu de port se bâtit comme une
## extension.

## La cible est le port.
const BUILD_HARBOUR_LIGHT: StringName = &"build_harbour_light"

## Envoyé au propriétaire quand une lumière s'éteint : `lighthouse` et `harbour_light`
## disent lesquelles.
const WENT_OUT: StringName = &"light_went_out"


static func harbour_light_order(port_id: int) -> Order:
	return Order.create(BUILD_HARBOUR_LIGHT, [], Vector2.ZERO, port_id)


## Huile qu'un port pirate garde au lieu de la revendre.
static func oil_kept(balance: Balance, port: Port) -> int:
	return balance.light_oil_kept if Lighthouse.is_in(port) or port.has_harbour_light else 0


func order_types() -> Array[StringName]:
	return [BUILD_HARBOUR_LIGHT]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	var port: Port = state.ports.get(order.target_id)
	if port == null or port.owner_id != player_id:
		return "Ce port n'est pas à vous"
	if port.has_harbour_light:
		return "Ce port a déjà son feu"
	if port.level < state.balance.harbour_light_level:
		return "Il faut un port de niveau %d" % state.balance.harbour_light_level
	if WorksiteSystem.is_under_way(state.worksites_of(port), port.position):
		return "Des travaux y sont déjà en cours"
	return Cost.refusal(state.balance, state.ports_of(player_id), _cost(state, player_id))


func apply_order(state: Match, player_id: int, order: Order) -> void:
	var port: Port = state.ports[order.target_id]
	WorksiteSystem.start(state, port, Worksite.create(
		Worksite.Kind.HARBOUR_LIGHT, port.position,
		state.balance.work_time_of(player_id, state.balance.building_time)
	), _cost(state, player_id))


func tick(state: Match, _delta: float) -> void:
	for site: Worksite in WorksiteSystem.finish(state, Worksite.Kind.HARBOUR_LIGHT):
		state.ports[site.port_id].has_harbour_light = true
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
