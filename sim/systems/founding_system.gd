class_name FoundingSystem
extends GameSystem
## Un navire portant un explorateur rejoint un emplacement libre, le réserve, puis
## y fonde un port, qui reçoit tout son chargement. S'il s'éloigne ou coule, l'emplacement redevient libre.

const FOUND: StringName = &"found_port"
## Envoyé au fondateur, avec les points gagnés.
const FOUNDED: StringName = &"port_founded"
## Envoyé au joueur dont le navire arrive alors que sa limite est atteinte.
const REFUSED: StringName = &"founding_refused"

## Absorbe les arrondis du compte à rebours.
const TIME_MARGIN: float = 0.001


static func found_order(ship_ids: Array[int], site_id: int) -> Order:
	return Order.create(FOUND, ship_ids, Vector2.ZERO, site_id)


func setup(state: Match, _config: MatchConfig) -> void:
	for point: Vector2 in state.map.port_sites:
		state.add_port_site(point)


func order_types() -> Array[StringName]:
	return [FOUND]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	if order.ship_ids.is_empty():
		return "Aucun navire sélectionné"
	var site: PortSite = state.port_sites.get(order.target_id)
	if site == null:
		return "Cet emplacement n'est plus libre"
	# Sans voir la fondation, le joueur la découvre en arrivant : refuser l'ordre
	# trahirait le navire caché.
	if (
		site.is_reserved()
		and site.founder_id != player_id
		and FogOfWar.sees_founding(state, player_id, site)
	):
		return "Cet emplacement est déjà réservé"
	if nearest_with_explorer(state.ships, order.ship_ids, site) == null:
		return "Il faut un explorateur à bord pour fonder un port"
	if site.founder_id != player_id and is_limit_reached(state, player_id):
		return _limit_message(state, player_id)
	return ""


## Un seul navire suffit : les autres du groupe gardent leur ordre en cours.
func apply_order(state: Match, _player_id: int, order: Order) -> void:
	var site: PortSite = state.port_sites[order.target_id]
	var ship: Ship = nearest_with_explorer(state.ships, order.ship_ids, site)
	if ship.founding_site_id == site.id:
		return
	ship.cancel_orders()
	ship.founding_site_id = site.id
	ship.has_destination = true
	ship.destination = state.navigation.nearest_navigable(site.position)


func tick(state: Match, delta: float) -> void:
	for site: PortSite in state.port_sites.values():
		if site.is_reserved() and not _is_still_founding(state, site):
			site.release()
	for ship: Ship in state.ships.values():
		if ship.founding_site_id == 0:
			continue
		var site: PortSite = state.port_sites.get(ship.founding_site_id)
		if site == null or not ship.has_explorer:
			ship.cancel_orders()
		elif _is_in_range(state, ship, site):
			ship.has_destination = false
			_work(state, ship, site, delta)


## Un emplacement réservé par un autre navire fait attendre celui-ci.
func _work(state: Match, ship: Ship, site: PortSite, delta: float) -> void:
	if not site.is_reserved():
		if is_limit_reached(state, ship.owner_id):
			ship.cancel_orders()
			state.emit_event(MatchEvent.create(
				REFUSED, {"reason": _limit_message(state, ship.owner_id)}
			), [ship.owner_id])
			return
		site.founding_ship_id = ship.id
		site.founder_id = ship.owner_id
		site.founding_time_left = state.balance.port_founding_time
	if site.founding_ship_id != ship.id:
		return
	site.founding_time_left -= delta
	if site.founding_time_left <= TIME_MARGIN:
		state.port_sites.erase(site.id)
		var port: Port = state.add_port(ship.owner_id, site.position)
		# Tout entre, même au-delà de la limite du stock : rien n'est perdu.
		for goods: int in ship.hold:
			port.add_goods(goods)
		ship.hold.clear()
		ship.has_explorer = false
		ship.cancel_orders()
		var points: int = state.balance.port_founding_points
		state.add_score(ship.owner_id, points)
		state.emit_event(MatchEvent.create(
			FOUNDED, {"position": site.position, "points": points, "port_name": port.port_name}
		), [ship.owner_id])


func _is_still_founding(state: Match, site: PortSite) -> bool:
	var ship: Ship = state.ships.get(site.founding_ship_id)
	return (
		ship != null
		and ship.owner_id == site.founder_id
		and ship.founding_site_id == site.id
		and _is_in_range(state, ship, site)
	)


func _is_in_range(state: Match, ship: Ship, site: PortSite) -> bool:
	return ship.position.distance_to(site.position) <= state.balance.port_founding_range


## Celui de ces navires qui fondera ici, ou null. `ships` : navires par numéro.
static func nearest_with_explorer(
	ships: Dictionary[int, Ship], ship_ids: Array[int], site: PortSite
) -> Ship:
	var nearest: Ship = null
	for ship_id: int in ship_ids:
		var ship: Ship = ships.get(ship_id)
		if ship == null or not ship.has_explorer:
			continue
		if nearest == null or (
			ship.position.distance_to(site.position) < nearest.position.distance_to(site.position)
		):
			nearest = ship
	return nearest


## Une fondation en cours compte déjà comme un port.
static func is_limit_reached(state: Match, player_id: int) -> bool:
	var count: int = 0
	for port: Port in state.ports.values():
		count += int(port.owner_id == player_id)
	for site: PortSite in state.port_sites.values():
		count += int(site.founder_id == player_id)
	return count >= state.players[player_id].max_ports


func _limit_message(state: Match, player_id: int) -> String:
	return "Limite de %d ports atteinte : marque des points pour en fonder d'autres" % (
		state.players[player_id].max_ports
	)
