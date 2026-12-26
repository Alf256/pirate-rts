class_name WhaleRamSystem
extends GameSystem
## Une vieille baleine en surface heurte le navire qui passe trop près. Elle ne poursuit
## personne : c'est aux navires de l'éviter.

## Envoyé au propriétaire du navire et à ceux qui voient l'endroit.
const RAMMED: StringName = &"whale_rammed"


func tick(state: Match, delta: float) -> void:
	for whale: Whale in state.whales.values():
		whale.ram_wait = maxf(whale.ram_wait - delta, 0.0)
		# Chassée, elle se cache à qui ne voit pas son chasseur : un choc la trahirait.
		if (
			state.balance.whale_ram_damage.has(whale.level) and whale.ram_wait <= 0.0
			and not whale.is_under and whale.hunter_id == 0
		):
			_ram(state, whale)


## Le plus proche seulement.
func _ram(state: Match, whale: Whale) -> void:
	var struck: Ship = null
	var reach: float = state.balance.whale_ram_range
	for ship: Ship in state.ships.values():
		var distance: float = ship.position.distance_to(whale.position)
		if distance < reach and not ship.is_raft and not ship.is_rescue and ship.hull > 0.0:
			reach = distance
			struck = ship
	if struck == null:
		return
	whale.ram_wait = state.balance.whale_ram_wait
	var before: float = struck.hull
	# Personne n'y gagne rien si le navire coule.
	struck.take_shot(state.balance, state.balance.whale_ram_damage[whale.level], 0)
	struck.last_foe_id = 0
	state.emit_event(MatchEvent.create(RAMMED, {
		"ship_id": struck.id, "owner_id": struck.owner_id, "position": struck.position,
		"breed": whale.breed, "damage": before - maxf(struck.hull, 0.0),
	}), FogOfWar.witnesses(state, [struck.position], [struck.owner_id]))
