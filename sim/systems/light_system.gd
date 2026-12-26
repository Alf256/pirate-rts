class_name LightSystem
extends GameSystem
## Le phare brûle 1 huile par nuit, prise au crépuscule dans le stock de son port. Sans
## huile, il s'éteint, et se rallume dès qu'il en arrive. De jour, il n'en faut pas. Son
## propriétaire peut l'éteindre : il ne voit alors plus rien et ne brûle rien. Rallumé dans
## une nuit déjà payée, il ne reprend pas d'huile.

## La cible est le port.
const TURN_ON: StringName = &"turn_light_on"
const TURN_OFF: StringName = &"turn_light_off"

## Envoyé au propriétaire quand son phare s'éteint faute d'huile.
const WENT_OUT: StringName = &"light_went_out"


static func turn_on_order(port_id: int) -> Order:
	return Order.create(TURN_ON, [], Vector2.ZERO, port_id)


static func turn_off_order(port_id: int) -> Order:
	return Order.create(TURN_OFF, [], Vector2.ZERO, port_id)


## Huile qu'un port pirate garde au lieu de la revendre.
static func oil_kept(balance: Balance, port: Port) -> int:
	return balance.light_oil_kept if Lighthouse.is_in(port) else 0


func order_types() -> Array[StringName]:
	return [TURN_ON, TURN_OFF]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	var port: Port = state.ports.get(order.target_id)
	if port == null or port.owner_id != player_id:
		return "Ce port n'est pas à vous"
	if not Lighthouse.is_in(port):
		return "Ce port n'a pas de phare"
	return ""


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	state.ports[order.target_id].is_light_turned_off = order.type == TURN_OFF


func tick(state: Match, _delta: float) -> void:
	var is_night: bool = DayCycle.night_share(state.balance, state.time) > 0.0
	for port: Port in state.ports.values():
		_burn(state, port, is_night)


func _burn(state: Match, port: Port, is_night: bool) -> void:
	if not Lighthouse.is_in(port):
		# Le prochain sera neuf : allumé, et sans huile payée.
		port.is_light_turned_off = false
		port.is_light_fed = false
		port.is_light_out = false
		return
	if not is_night:
		port.is_light_fed = false
	elif not port.is_light_turned_off and not port.is_light_fed:
		port.is_light_fed = port.stock_of(Goods.WHALE_OIL) > 0
		if port.is_light_fed:
			port.take_goods(Goods.WHALE_OIL)
	var lacks_oil: bool = is_night and not port.is_light_turned_off and not port.is_light_fed
	if lacks_oil and not port.is_light_starved:
		state.emit_event(MatchEvent.create(WENT_OUT), [port.owner_id])
	port.is_light_starved = lacks_oil
	port.is_light_out = lacks_oil or port.is_light_turned_off
