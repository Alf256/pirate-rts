class_name TestFleet
extends RefCounted


## Navires de départ ordinaires, qui coulent et se capturent : pour tester une règle
## commune. Celles du navire amiral sont testées dans flagship_test.
static func without_flagships(simulation: Simulation) -> Simulation:
	for ship: Ship in simulation._state.ships.values():
		ship.is_flagship = false
	return simulation
