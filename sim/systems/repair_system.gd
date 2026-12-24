class_name RepairSystem
extends GameSystem
## Un port répare lentement les navires de son propriétaire restés à proximité.
## Plusieurs ports proches ne réparent pas plus vite.


func tick(state: Match, delta: float) -> void:
	var balance: Balance = state.balance
	for ship: Ship in state.ships.values():
		ship.is_repairing = ship.hull < balance.max_hull and _has_port_nearby(state, ship)
		if ship.is_repairing:
			ship.hull = minf(ship.hull + balance.port_repair_per_second * delta, balance.max_hull)


func _has_port_nearby(state: Match, ship: Ship) -> bool:
	for port: Port in state.ports.values():
		if port.owner_id != ship.owner_id:
			continue
		if port.position.distance_to(ship.position) <= state.balance.port_repair_range:
			return true
	return false
