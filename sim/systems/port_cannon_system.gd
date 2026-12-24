class_name PortCannonSystem
extends GameSystem
## Un port tire sur l'ennemi le plus proche, dans toutes les directions. Une tour
## ajoute un canon.
## SinkingSystem retire ensuite les navires détruits.

const FIRED: StringName = &"port_fired"

## Absorbe les arrondis du compte à rebours.
const RELOAD_MARGIN: float = 0.001


func tick(state: Match, delta: float) -> void:
	for port: Port in state.ports.values():
		port.cannon_reload = maxf(port.cannon_reload - delta, 0.0)
		if port.cannon_reload > RELOAD_MARGIN:
			continue
		var cannons: int = 2 if port.has_building(Building.TOWER) else 1
		for cannon: int in cannons:
			_fire(state, port)


func _fire(state: Match, port: Port) -> void:
	var target: Ship = _nearest_enemy(state, port)
	if target == null:
		return
	target.hull -= state.balance.port_cannon_damage_at(port.level)
	port.cannon_reload = state.balance.port_cannon_reload_time
	state.emit_event(MatchEvent.create(FIRED, {
		"port_id": port.id,
		"target_id": target.id,
		"from": port.position,
		"to": target.position,
	}), FogOfWar.witnesses(
		state, [port.position, target.position], [port.owner_id, target.owner_id]
	))


func _nearest_enemy(state: Match, port: Port) -> Ship:
	var nearest: Ship = null
	var nearest_distance: float = state.balance.port_cannon_range
	for ship: Ship in state.ships.values():
		var distance: float = port.position.distance_to(ship.position)
		if ship.owner_id == port.owner_id or ship.is_protected or distance > nearest_distance:
			continue
		# Déjà coulé par l'autre canon.
		if ship.hull <= 0.0:
			continue
		if BoardingSystem.is_spared_by(state, port.owner_id, ship):
			continue
		nearest = ship
		nearest_distance = distance
	return nearest
