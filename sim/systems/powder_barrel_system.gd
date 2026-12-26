class_name PowderBarrelSystem
extends GameSystem
## Un baril posé explose après quelques secondes et abîme le bâtiment qu'il touche. Des
## soldats du défenseur qui l'atteignent avant éteignent la mèche.

const EXPLODED: StringName = &"barrel_exploded"
const SNUFFED: StringName = &"barrel_snuffed"

## Absorbe les arrondis du compte.
const MARGIN: float = 0.001


## Contre le mur, du côté de ceux qui le posent.
static func place(state: Match, soldiers: Soldiers, port_id: int, building_place: Vector2) -> void:
	var barrel := PowderBarrel.new()
	barrel.id = state.new_id()
	barrel.owner_id = soldiers.owner_id
	barrel.position = building_place.move_toward(
		soldiers.position, state.ports[port_id].radius_at(state.balance, building_place)
	)
	barrel.time_left = state.balance.barrel_fuse_time
	barrel.port_id = port_id
	barrel.building_place = building_place
	barrel.soldiers_id = soldiers.id
	state.barrels[barrel.id] = barrel


func tick(state: Match, delta: float) -> void:
	for barrel: PowderBarrel in state.barrels.values():
		var port: Port = state.ports.get(barrel.port_id)
		if (
			port == null or port.owner_id == barrel.owner_id
			or port.building_at(barrel.building_place) < 0
		):
			# Le bâtiment est déjà tombé, ou pris.
			state.barrels.erase(barrel.id)
			continue
		barrel.time_left -= delta
		if _is_reached(state, barrel, port.owner_id):
			_end(state, barrel, SNUFFED)
		elif barrel.time_left <= MARGIN:
			_end(state, barrel, EXPLODED)
			_blow_up(state, barrel, port)


func _is_reached(state: Match, barrel: PowderBarrel, defender_id: int) -> bool:
	return state.soldiers.values().any(func(unit: Soldiers) -> bool:
		return (
			unit.owner_id == defender_id and not unit.is_aboard()
			and unit.position.distance_to(barrel.position) <= state.balance.barrel_snuff_range
		)
	)


func _end(state: Match, barrel: PowderBarrel, type: StringName) -> void:
	state.barrels.erase(barrel.id)
	state.emit_event(
		MatchEvent.create(type, {"position": barrel.position}),
		FogOfWar.witnesses(state, [barrel.position], [])
	)


func _blow_up(state: Match, barrel: PowderBarrel, port: Port) -> void:
	BuildingRepairSystem.damage(state, port, barrel.building_place, state.balance.barrel_damage)
	var soldiers: Soldiers = state.soldiers.get(barrel.soldiers_id)
	if soldiers != null and port.building_at(barrel.building_place) < 0:
		soldiers.gain_experience(state.balance, state.balance.soldiers_wreck_experience)
