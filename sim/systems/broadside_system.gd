class_name BroadsideSystem
extends GameSystem
## Chaque flanc tire seul sur un ennemi à portée, puis recharge de son côté.
## Le tir touche toujours. SinkingSystem retire ensuite les navires détruits.

const FIRED: StringName = &"broadside_fired"

## Absorbe les arrondis du compte à rebours.
const RELOAD_MARGIN: float = 0.001


func tick(state: Match, delta: float) -> void:
	for ship: Ship in state.ships.values():
		if ship.is_protected:
			continue
		ship.larboard_reload = _work_flank(
			state, ship, ship.larboard(), ship.larboard_reload - delta
		)
		ship.starboard_reload = _work_flank(
			state, ship, -ship.larboard(), ship.starboard_reload - delta
		)


## Tire si possible et renvoie le temps de recharge restant.
func _work_flank(state: Match, ship: Ship, flank: Vector2, reload: float) -> float:
	if reload > RELOAD_MARGIN:
		return reload
	var target: Ship = _target_for(state, ship, flank)
	if target == null:
		return 0.0
	var was_afloat: bool = target.hull > 0.0
	target.hull -= state.balance.broadside_damage
	if was_afloat and target.hull <= 0.0:
		target.sunk_by_id = ship.id
	state.emit_event(MatchEvent.create(FIRED, {
		"ship_id": ship.id,
		"target_id": target.id,
		"from": ship.position,
		"to": target.position,
	}), FogOfWar.witnesses(
		state, [ship.position, target.position], [ship.owner_id, target.owner_id]
	))
	return state.balance.broadside_reload_time


## La cible ordonnée d'abord, sinon l'ennemi le plus proche.
func _target_for(state: Match, ship: Ship, flank: Vector2) -> Ship:
	var nearest: Ship = null
	var nearest_distance: float = INF
	for other: Ship in state.ships.values():
		if other.owner_id == ship.owner_id or other.is_protected:
			continue
		var to_other: Vector2 = other.position - ship.position
		var distance: float = to_other.length()
		if distance > state.balance.broadside_range:
			continue
		if absf(flank.angle_to(to_other)) > state.balance.broadside_arc / 2.0:
			continue
		if BoardingSystem.is_spared_by(state, ship.owner_id, other):
			continue
		if other.id == ship.attack_target_id or other.id == ship.boarding_target_id:
			return other
		if distance < nearest_distance:
			nearest = other
			nearest_distance = distance
	return nearest
