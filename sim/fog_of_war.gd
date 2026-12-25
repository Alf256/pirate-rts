class_name FogOfWar
extends RefCounted
## Dit ce que chaque joueur voit autour de ses navires, de ses ports et de ses soldats
## à terre. La carte, les emplacements et les ports sont connus de tous.


## Vrai si un navire, un port ou des soldats du joueur voient ce point de la carte.
static func sees(state: Match, player_id: int, point: Vector2) -> bool:
	for ship: Ship in state.ships.values():
		if ship.owner_id == player_id and _within(ship.position, point, state.balance.ship_vision):
			return true
	for port: Port in state.ports.values():
		if port.owner_id == player_id and _within(port.position, point, state.balance.port_vision):
			return true
	for unit: Soldiers in state.soldiers.values():
		if unit.owner_id == player_id and not unit.is_aboard() and (
			_within(unit.position, point, state.balance.soldiers_vision)
		):
			return true
	return false


static func sees_ship(state: Match, player_id: int, ship: Ship) -> bool:
	return ship.owner_id == player_id or sees(state, player_id, ship.position)


## À bord, ils se voient avec leur navire, et personne ne les voit en Europe.
static func sees_soldiers(state: Match, player_id: int, soldiers: Soldiers) -> bool:
	if soldiers.owner_id == player_id:
		return true
	return not state.voyages.has(soldiers.ship_id) and sees(state, player_id, soldiers.position)


## Une fondation se voit avec le navire qui la mène, pas avec l'emplacement :
## sinon elle trahirait un navire caché tout proche.
static func sees_founding(state: Match, player_id: int, site: PortSite) -> bool:
	if site.founder_id == player_id:
		return true
	var ship: Ship = state.ships.get(site.founding_ship_id)
	return ship != null and sees_ship(state, player_id, ship)


## Seulement les morceaux à portée de vue : ils n'indiquent pas où est le navire.
static func seen_trails(state: Match, player_id: int) -> Array[WakeTrail]:
	# Des centaines de morceaux à trier par vue : on ne cherche ce qui
	# voit qu'une fois, et le dernier qui a vu un morceau voit souvent le suivant.
	var places := PackedVector2Array()
	var ranges := PackedFloat32Array()
	for ship: Ship in state.ships.values():
		if ship.owner_id == player_id:
			places.append(ship.position)
			ranges.append(state.balance.ship_vision ** 2)
	for port: Port in state.ports.values():
		if port.owner_id == player_id:
			places.append(port.position)
			ranges.append(state.balance.port_vision ** 2)
	for unit: Soldiers in state.soldiers.values():
		if unit.owner_id == player_id and not unit.is_aboard():
			places.append(unit.position)
			ranges.append(state.balance.soldiers_vision ** 2)
	var seen: Array[WakeTrail] = []
	var last: int = 0
	for trail: WakeTrail in state.wake_trails:
		var point: Vector2 = trail.position
		if last < places.size() and places[last].distance_squared_to(point) <= ranges[last]:
			seen.append(trail)
			continue
		for index: int in places.size():
			if places[index].distance_squared_to(point) <= ranges[index]:
				seen.append(trail)
				last = index
				break
	return seen


## Destinataires d'un événement qui révèle des positions : les joueurs concernés
## et ceux qui voient tous les points cités.
static func witnesses(
	state: Match, points: Array[Vector2], involved_ids: Array[int]
) -> Array[int]:
	var found: Array[int] = []
	for player_id: int in state.players:
		if player_id in involved_ids or points.all(
			func(point: Vector2) -> bool: return sees(state, player_id, point)
		):
			found.append(player_id)
	return found


static func _within(center: Vector2, point: Vector2, radius: float) -> bool:
	return center.distance_squared_to(point) <= radius * radius
