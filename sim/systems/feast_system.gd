class_name FeastSystem
extends GameSystem
## Un village donne une fête : elle se paie en bonheur, dure, puis rapporte des points de
## victoire à son propriétaire. Un village pris pendant sa fête la perd (`Match.transfer_port`).

const HOLD: StringName = &"hold_feast"
## Envoyé au propriétaire et à ceux qui voient le village.
const ENDED: StringName = &"feast_ended"

const UNDER_WAY: String = "Une fête bat déjà son plein dans ce village"
## Absorbe les arrondis du compte à rebours.
const TIME_MARGIN: float = 0.001


static func hold_order(port_id: int) -> Order:
	return Order.create(HOLD, [], Vector2.ZERO, port_id)


func order_types() -> Array[StringName]:
	return [HOLD]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	var port: Port = state.ports.get(order.target_id)
	if port == null or port.owner_id != player_id:
		return "Ce village n'est pas à vous"
	if state.players[player_id].faction != Faction.ISLANDER:
		return "Seul un village indigène donne des fêtes"
	if port.is_feasting():
		return UNDER_WAY
	return Cost.refusal(state.balance, port, state.balance.feast_cost)


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	var port: Port = state.ports[order.target_id]
	Cost.pay(state.balance, port, state.balance.feast_cost)
	port.feast_time_left = state.balance.feast_time


func tick(state: Match, delta: float) -> void:
	for port: Port in state.ports.values():
		if not port.is_feasting():
			continue
		port.feast_time_left -= delta
		if port.feast_time_left > TIME_MARGIN:
			continue
		port.feast_time_left = 0.0
		state.add_score(port.owner_id, state.balance.feast_points)
		state.emit_event(MatchEvent.create(ENDED, {
			"owner_id": port.owner_id, "position": port.position, "port_name": port.port_name,
			"points": state.balance.feast_points,
		}), FogOfWar.witnesses(state, [port.position], [port.owner_id]))
