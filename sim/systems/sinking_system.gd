class_name SinkingSystem
extends GameSystem
## Retire les navires sans coque, avec leur cargaison et leur explorateur. Un navire
## amiral devient un radeau à la place.
## Le navire qui a porté le coup fatal gagne de l'expérience.
## Passe après tous les tirs : deux navires peuvent se couler au même instant.

const SUNK: StringName = &"ship_sunk"
## Envoyé au joueur assuré : la colonie qui reçoit sa cargaison, et combien.
const INSURED: StringName = &"cargo_insured"


func tick(state: Match, _delta: float) -> void:
	var sunk: Array[Ship] = state.ships.values().filter(
		func(ship: Ship) -> bool: return ship.hull <= 0.0
	)
	# Annoncés avant d'être retirés : ils comptent encore comme témoins.
	for ship: Ship in sunk:
		state.emit_event(MatchEvent.create(SUNK, {
			"ship_id": ship.id,
			"owner_id": ship.owner_id,
			"faction": state.faction_of(ship.owner_id),
			"type": ship.type,
			"ship_class": ship.ship_class,
			"broadside": state.balance.broadside_of(ship),
			"is_flagship": ship.is_flagship,
			"position": ship.position,
			"heading": ship.heading,
		}), FogOfWar.witnesses(state, [ship.position], [ship.owner_id]))
	for ship: Ship in sunk:
		var winner: Ship = state.ships.get(ship.sunk_by_id)
		if winner != null:
			winner.gain_experience(state.balance)
		ConvoySystem.lose(state, ship, ship.last_foe_id)
		TreasureFleetSystem.lose(state, ship)
		_refund(state, ship)
		if ship.is_flagship:
			FlagshipSystem.become_raft(state, ship)
		else:
			state.ships.erase(ship.id)


## Assurance : la cargaison coulée revient au port le plus proche de son joueur, même au-delà de la
## limite du stock. Un navire marchand n'est pas à lui : ses règles sont dans son système.
func _refund(state: Match, ship: Ship) -> void:
	if ship.is_trader or not ship.has_cargo or (
		state.balance.skill_bonus(ship.owner_id, &"insurance") == 0
	):
		return
	var nearest: Port = null
	for port: Port in state.ports_of(ship.owner_id):
		if nearest == null or (
			port.position.distance_to(ship.position) < nearest.position.distance_to(ship.position)
		):
			nearest = port
	if nearest == null:
		return
	for goods: int in ship.hold:
		nearest.add_goods(goods)
	state.emit_event(MatchEvent.create(INSURED, {
		"port_name": nearest.port_name, "count": ship.hold.size(),
	}), [ship.owner_id])
