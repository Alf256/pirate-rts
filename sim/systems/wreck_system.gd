class_name WreckSystem
extends GameSystem
## L'épave d'un navire amiral garde ses modules. Reconstruit, il s'arrête à côté et les
## reprend. Aucun autre navire ne le peut.

## Envoyé au propriétaire seul.
const RECOVERED: StringName = &"wreck_recovered"

## Absorbe les arrondis du compte.
const MARGIN: float = 0.0001


## Avant que le navire ne perde ses modules. L'ancienne épave disparaît dans tous les cas ;
## sans module à reprendre, il n'y en a pas de nouvelle.
static func leave(state: Match, ship: Ship) -> void:
	state.wrecks.erase(ship.owner_id)
	if ship.modules.is_empty():
		return
	var wreck := Wreck.new()
	wreck.owner_id = ship.owner_id
	wreck.position = state.navigation.nearest_navigable(ship.position)
	wreck.heading = ship.heading
	wreck.type = ship.type
	wreck.modules = ship.modules.duplicate()
	state.wrecks[ship.owner_id] = wreck


func tick(state: Match, delta: float) -> void:
	for wreck: Wreck in state.wrecks.values():
		var ship: Ship = _searcher(state, wreck)
		if ship == null:
			wreck.search_progress = 0.0
			continue
		wreck.search_progress += delta / state.balance.wreck_search_time
		if wreck.search_progress >= 1.0 - MARGIN:
			_recover(state, wreck, ship)


## Le navire amiral du propriétaire, arrêté à portée, ou null.
func _searcher(state: Match, wreck: Wreck) -> Ship:
	for ship: Ship in state.ships.values():
		if (
			ship.is_flagship and ship.owner_id == wreck.owner_id and not ship.is_raft
			and not ship.has_destination
			and ship.position.distance_to(wreck.position) <= state.balance.wreck_search_range
		):
			return ship
	return null


## Chaque module retrouve son emplacement. Un module posé entre-temps ne reste que si
## l'emplacement était vide avant la destruction.
func _recover(state: Match, wreck: Wreck, ship: Ship) -> void:
	var max_hull: float = state.balance.max_hull_of(ship)
	var later: Array[int] = ship.modules.slice(wreck.modules.size())
	ship.modules = wreck.modules + later
	ship.hull += maxf(state.balance.max_hull_of(ship) - max_hull, 0.0)
	ship.hull = minf(ship.hull, state.balance.max_hull_of(ship))
	state.wrecks.erase(wreck.owner_id)
	state.emit_event(MatchEvent.create(RECOVERED), [wreck.owner_id])
