class_name SinkingSystem
extends GameSystem
## Retire les navires sans coque, avec leur cargaison et leur explorateur.
## Passe après tous les tirs : deux navires peuvent se couler au même instant.

const SUNK: StringName = &"ship_sunk"


func tick(state: Match, _delta: float) -> void:
	for ship: Ship in state.ships.values():
		if ship.hull > 0.0:
			continue
		state.ships.erase(ship.id)
		state.emit_event(MatchEvent.create(SUNK, {
			"ship_id": ship.id,
			"owner_id": ship.owner_id,
			"faction": state.players[ship.owner_id].faction,
			"position": ship.position,
			"heading": ship.heading,
		}))
