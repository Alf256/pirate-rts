class_name PortCannonSystem
extends GameSystem
## Un port tire sur l'ennemi le plus proche, navire ou soldats à terre, dans toutes les
## directions. Une tour
## et un Fort ajoutent des canons.
## SinkingSystem retire ensuite les navires détruits.

const FIRED: StringName = &"port_fired"

## Absorbe les arrondis du compte à rebours.
const RELOAD_MARGIN: float = 0.001


func tick(state: Match, delta: float) -> void:
	for port: Port in state.ports.values():
		port.cannon_reload = maxf(port.cannon_reload - delta, 0.0)
		if port.cannon_reload > RELOAD_MARGIN:
			continue
		for cannon: int in port.cannons(state.balance):
			_fire(state, port)


func _fire(state: Match, port: Port) -> void:
	var target: Ship = _nearest_enemy(state, port)
	var soldiers: Soldiers = _nearest_soldiers(state, port)
	if soldiers != null and (target == null or (
		soldiers.position.distance_to(port.position) < target.position.distance_to(port.position)
	)):
		_fire_at_soldiers(state, port, soldiers)
		return
	if target == null:
		return
	target.take_shot(state.balance, state.balance.port_cannon_damage_at(port.level), 0)
	ConvoySystem.provoke(state, target, port.owner_id)
	port.cannon_reload = state.balance.port_cannon_reload_time_of(port.owner_id)
	state.emit_event(MatchEvent.create(FIRED, {
		"port_id": port.id,
		"target_id": target.id,
		"from": port.battery(),
		"is_fort": port.has_building(Building.FORT),
		"to": target.position,
	}), FogOfWar.witnesses(
		state, [port.position, target.position], [port.owner_id, target.owner_id]
	))


func _fire_at_soldiers(state: Match, port: Port, soldiers: Soldiers) -> void:
	port.cannon_reload = state.balance.port_cannon_reload_time_of(port.owner_id)
	state.emit_event(MatchEvent.create(FIRED, {
		"port_id": port.id,
		"target_id": soldiers.id,
		"from": port.battery(),
		"is_fort": port.has_building(Building.FORT),
		"to": soldiers.position,
	}), FogOfWar.witnesses(
		state, [port.position, soldiers.position], [port.owner_id, soldiers.owner_id]
	))
	LandCombatSystem.hit_by_cannon(state, soldiers, state.balance.port_cannon_soldiers_hit)


## Une montagne les protège, pas les murs de la ville.
func _nearest_soldiers(state: Match, port: Port) -> Soldiers:
	var nearest: Soldiers = null
	var nearest_distance: float = state.balance.port_cannon_range
	for unit: Soldiers in state.soldiers.values():
		if unit.owner_id == port.owner_id or unit.is_aboard():
			continue
		var distance: float = unit.position.distance_to(port.position)
		if distance <= nearest_distance and (
			LineOfFire.is_over_ground(state, port.position, unit.position)
		):
			nearest = unit
			nearest_distance = distance
	return nearest


func _nearest_enemy(state: Match, port: Port) -> Ship:
	var nearest: Ship = null
	var nearest_distance: float = state.balance.port_cannon_range
	for ship: Ship in state.ships.values():
		var distance: float = port.position.distance_to(ship.position)
		if ship.owner_id == port.owner_id or ship.is_out_of_combat() or distance > nearest_distance:
			continue
		# Déjà coulé par l'autre canon.
		if ship.hull <= 0.0:
			continue
		if BoardingSystem.is_spared_by(state, port.owner_id, ship) or (
			ConvoySystem.is_spared(state, port.owner_id, null, ship)
		):
			continue
		nearest = ship
		nearest_distance = distance
	return nearest
