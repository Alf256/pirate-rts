class_name RescueSystem
extends GameSystem
## Un joueur sans aucun navire en reçoit un d'Europe, avec un explorateur. Un joueur
## qui n'a plus ni port ni explorateur pour en fonder un en reçoit un aussi. Il fait
## route seul vers le port le plus proche et reste protégé jusqu'à un port allié.

## Envoyé au joueur secouru.
const SENT: StringName = &"rescue_sent"


## Raison du refus si ces navires ne peuvent pas attaquer cette cible, ou "".
static func combat_rejection(state: Match, order: Order) -> String:
	if state.ships[order.target_id].is_raft:
		return "Un radeau ne peut pas être attaqué"
	if state.ships[order.target_id].launching != null:
		return "Ce navire n'est pas encore à l'eau"
	if state.ships[order.target_id].is_protected:
		return "Ce navire de secours est protégé jusqu'à son port"
	return firing_rejection(state, order)


## Raison du refus si aucun de ces navires ne peut tirer, ou "".
static func firing_rejection(state: Match, order: Order) -> String:
	if order.ship_ids.is_empty():
		return "Aucun navire sélectionné"
	for ship_id: int in order.ship_ids:
		if not state.ships[ship_id].is_out_of_combat():
			return ""
	if state.ships[order.ship_ids[0]].is_raft:
		return "Un radeau n'a pas de canons"
	return "Un navire de secours ne peut pas attaquer avant d'atteindre un port"


func tick(state: Match, _delta: float) -> void:
	for ship: Ship in state.ships.values():
		if ship.is_protected and _is_at_own_port(state, ship):
			ship.is_protected = false
	for player_id: int in state.players:
		if state.fleet_size(player_id) == 0 or _is_stranded(state, player_id):
			_send(state, player_id)


## Sans port, et sans personne pour en fonder un : un navire en Europe revient toujours
## avec un explorateur.
func _is_stranded(state: Match, player_id: int) -> bool:
	if not state.ports_of(player_id).is_empty():
		return false
	for voyage: Voyage in state.voyages.values():
		if voyage.ship.owner_id == player_id:
			return false
	return not state.ships.values().any(func(ship: Ship) -> bool:
		return ship.owner_id == player_id and ship.has_explorer
	)


func _send(state: Match, player_id: int) -> void:
	var has_ships: bool = state.fleet_size(player_id) > 0
	var port: Port = _closest_port_to_europe(state, player_id)
	var height: float = port.position.y if port != null else state.map.bounds.get_center().y
	var ship: Ship = state.add_ship(
		player_id, VoyageSystem.europe_edge_point(state, height), PI, ShipClass.SMALL
	)
	ship.has_explorer = true
	ship.is_rescue = true
	ship.is_protected = true
	if port == null:
		# De quoi bâtir une scierie dans le port à fonder : sans elle, plus jamais de bois.
		for _load: int in state.balance.sawmill_cost.get(Goods.WOOD, 0):
			ship.hold.append(Goods.WOOD)
	if port != null:
		ship.has_destination = true
		ship.destination = state.navigation.nearest_navigable(port.position)
	state.emit_event(MatchEvent.create(SENT, {"has_ships": has_ships}), [player_id])


func _closest_port_to_europe(state: Match, player_id: int) -> Port:
	var closest: Port = null
	for port: Port in state.ports.values():
		if port.owner_id != player_id:
			continue
		if closest == null or port.position.x > closest.position.x:
			closest = port
	return closest


func _is_at_own_port(state: Match, ship: Ship) -> bool:
	for port: Port in state.ports.values():
		if port.owner_id != ship.owner_id:
			continue
		if port.position.distance_to(ship.position) <= state.balance.port_loading_range:
			return true
	return false
