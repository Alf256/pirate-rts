class_name PortCannonSystem
extends GameSystem
## Un port tire sur ses ennemis, navires, soldats à terre ou ouistitis, avec les canons qu'on voit : ceux de
## sa petite tour, de son Fort et de sa Tour. Chacun ne tire que dans l'arc devant lui.
## Sans canon, il ne tire pas.
## SinkingSystem retire ensuite les navires détruits.

const FIRED: StringName = &"port_fired"

## Absorbe les arrondis du compte à rebours.
const RELOAD_MARGIN: float = 0.001


func tick(state: Match, delta: float) -> void:
	for port: Port in state.ports.values():
		port.cannon_reload = maxf(port.cannon_reload - delta, 0.0)
		if port.cannon_reload > RELOAD_MARGIN:
			continue
		for gun: PortGun in PortGun.all_of(state.map, port, state.balance):
			_fire(state, port, gun)


## Un canon tire sur l'ennemi le plus proche parmi ceux de son arc, et sur aucun autre. Un voleur
## passe avant tous les autres.
func _fire(state: Match, port: Port, gun: PortGun) -> void:
	var thief: Marmoset = _nearest_marmoset(state, port, gun)
	if thief != null:
		_announce(state, port, gun, thief.id, thief.owner_id, thief.position)
		LandCombatSystem.scare_by_cannon(state, thief)
		return
	var target: Ship = _nearest_enemy(state, port, gun)
	var soldiers: Soldiers = _nearest_soldiers(state, port, gun)
	if soldiers != null and (target == null or (
		soldiers.position.distance_to(gun.place) < target.position.distance_to(gun.place)
	)):
		_announce(state, port, gun, soldiers.id, soldiers.owner_id, soldiers.position)
		LandCombatSystem.hit_by_cannon(state, gun.place, soldiers, state.balance.port_cannon_soldiers_hit)
		return
	if target == null:
		return
	target.take_shot(state.balance.port_cannon_damage_at(port.level), 0)
	ConvoySystem.provoke(state, target, port.owner_id)
	_announce(state, port, gun, target.id, target.owner_id, target.position)


func _announce(
	state: Match, port: Port, gun: PortGun, target_id: int, owner_id: int, target: Vector2
) -> void:
	port.cannon_reload = state.balance.port_cannon_reload_time_of(port.owner_id)
	state.emit_event(MatchEvent.create(FIRED, {
		"port_id": port.id,
		"target_id": target_id,
		"from": gun.place,
		"building": gun.building,
		"gun": gun.index,
		"to": target,
	}), FogOfWar.witnesses(state, [port.position, target], [port.owner_id, owner_id]))


## Une montagne les protège, pas les murs de la ville.
func _nearest_soldiers(state: Match, port: Port, gun: PortGun) -> Soldiers:
	var nearest: Soldiers = null
	var nearest_distance: float = state.balance.port_cannon_range
	for unit: Soldiers in state.soldiers.values():
		if unit.owner_id == port.owner_id or unit.is_aboard():
			continue
		var distance: float = unit.position.distance_to(gun.place)
		if distance <= nearest_distance and gun.covers(state.balance, unit.position) and (
			LineOfFire.is_over_ground(state, gun.place, unit.position)
		):
			nearest = unit
			nearest_distance = distance
	return nearest


func _nearest_marmoset(state: Match, port: Port, gun: PortGun) -> Marmoset:
	var nearest: Marmoset = null
	var nearest_distance: float = state.balance.port_cannon_range
	for marmoset: Marmoset in state.marmosets.values():
		var distance: float = marmoset.position.distance_to(gun.place)
		if marmoset.owner_id != port.owner_id and not marmoset.is_scared and (
			distance <= nearest_distance and gun.covers(state.balance, marmoset.position)
			and LineOfFire.is_over_ground(state, gun.place, marmoset.position)
		):
			nearest = marmoset
			nearest_distance = distance
	return nearest


func _nearest_enemy(state: Match, port: Port, gun: PortGun) -> Ship:
	var nearest: Ship = null
	var nearest_distance: float = state.balance.port_cannon_range
	for ship: Ship in state.ships.values():
		var distance: float = gun.place.distance_to(ship.position)
		if ship.owner_id == port.owner_id or ship.is_out_of_combat() or distance > nearest_distance:
			continue
		if not gun.covers(state.balance, ship.position):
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
