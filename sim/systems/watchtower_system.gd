class_name WatchtowerSystem
extends GameSystem
## Dès que leur poste a sa guérite, un des coureurs des bois y monte la garde : il tire au fusil sur
## les soldats ennemis à terre que son camp voit, et sur rien d'autre.

const FIRED: StringName = &"watchtower_fired"
## Absorbe les arrondis du compte à rebours.
const MARGIN: float = 0.001


func tick(state: Match, delta: float) -> void:
	for port: Port in state.ports.values():
		if port.runners_level < state.balance.watchtower_level:
			continue
		port.watchtower_reload = maxf(port.watchtower_reload - delta, 0.0)
		if port.watchtower_reload > MARGIN or state.soldiers.is_empty():
			continue
		var tower: Vector2 = _place_of(state, port)
		var target: Soldiers = _nearest_enemy(state, port, tower)
		if target != null:
			_fire(state, port, tower, target)


static func _place_of(state: Match, port: Port) -> Vector2:
	var camp: Deposit = state.map.deposit_for(
		port.position, state.balance.harvest_range, Goods.FURS
	)
	return FarmDomain.of_farm(
		state.balance, state.map, port, state.worksites_of(port), camp
	).spot_of(FarmExtension.RUNNERS).place


func _nearest_enemy(state: Match, port: Port, tower: Vector2) -> Soldiers:
	var nearest: Soldiers = null
	var nearest_distance: float = state.balance.watchtower_range
	for unit: Soldiers in state.soldiers.values():
		if unit.owner_id == port.owner_id or unit.is_aboard():
			continue
		var distance: float = unit.position.distance_to(tower)
		if (
			distance <= nearest_distance
			and FogOfWar.sees(state, port.owner_id, unit.position)
			and LineOfFire.is_over_ground(state, tower, unit.position)
		):
			nearest = unit
			nearest_distance = distance
	return nearest


func _fire(state: Match, port: Port, tower: Vector2, target: Soldiers) -> void:
	port.watchtower_reload = state.balance.watchtower_reload_time
	state.emit_event(MatchEvent.create(FIRED, {
		"port_id": port.id, "from": tower, "to": target.position,
	}), FogOfWar.witnesses(
		state, [tower, target.position], [port.owner_id, target.owner_id]
	))
	LandCombatSystem.hit_from_afar(state, target, state.balance.watchtower_hit)
