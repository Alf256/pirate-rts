class_name DriftSystem
extends GameSystem
## Un petit navire sans rien qui le leste, ni canon, ni cargaison, ni soldats, dérive
## lentement avec le vent quand il est à l'arrêt en mer. Près d'une côte ou d'un de ses
## ports, il est au mouillage et ne bouge pas : la dérive ne le mène donc jamais à terre.


func tick(state: Match, delta: float) -> void:
	if not state.map.has_weather:
		return
	var shift: Vector2 = state.wind.way() * state.balance.drift_speed * delta
	for ship: Ship in state.ships.values():
		if not (_is_light(state, ship) and _is_idle(ship)):
			continue
		var place: Vector2 = ship.position + shift
		if not _is_moored(state, ship, place) and state.navigation.is_navigable(place):
			ship.position = place


static func _is_light(state: Match, ship: Ship) -> bool:
	return (
		ship.ship_class == ShipClass.SMALL and ship.guns.is_empty() and not ship.has_cargo
		and state.soldiers_aboard(ship.id).is_empty()
	)


## Ni en route, ni occupé, ni pris dans un abordage.
static func _is_idle(ship: Ship) -> bool:
	return (
		not ship.has_destination and ship.anchor <= 0.0 and not ship.is_repairing and ship.launching == null
		and not ship.is_raft and not ship.is_trader
		and ship.boarding_target_id == 0 and ship.boarding_progress <= 0.0
		and ship.loading_port_id == 0 and ship.exchange_port_id == 0
		and ship.founding_site_id == 0
	)


static func _is_moored(state: Match, ship: Ship, place: Vector2) -> bool:
	var balance: Balance = state.balance
	for port: Port in state.ports_of(ship.owner_id):
		if port.position.distance_to(place) <= balance.port_repair_range:
			return true
	return (
		not state.map.islands.is_empty()
		and state.map.closest_coast_point(place).distance_to(place) <= balance.mooring_distance
	)
