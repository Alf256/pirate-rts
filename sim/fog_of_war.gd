class_name FogOfWar
extends RefCounted
## Dit ce que chaque joueur voit autour de ses navires, de ses ports et de ses soldats
## à terre. La nuit, chacun voit moins loin. La carte, les emplacements et les ports sont
## connus de tous.

## Finesse du contour d'une tempête, pour savoir si on la voit.
const STORM_POINTS: int = 48


## Vrai si un navire, un port ou des soldats du joueur voient ce point de la carte.
## `beyond` s'ajoute à la portée de chacun.
static func sees(state: Match, player_id: int, point: Vector2, beyond: float = 0.0) -> bool:
	var light: float = DayCycle.vision_share(state.balance, state.time)
	for ship: Ship in state.ships.values():
		if ship.owner_id == player_id and (
			_within(ship.position, point, state.balance.ship_vision_of(ship) * light + beyond)
		):
			return true
	for port: Port in state.ports.values():
		if port.owner_id == player_id and (
			_within(port.position, point, state.balance.port_vision * light + beyond)
			or Lighthouse.is_lit(state.balance, port, point, beyond)
		):
			return true
	for unit: Soldiers in state.soldiers.values():
		if unit.owner_id == player_id and not unit.is_aboard() and (
			_within(unit.position, point, state.balance.soldiers_vision * light + beyond)
		):
			return true
	return false


static func sees_ship(state: Match, player_id: int, ship: Ship) -> bool:
	return ship.owner_id == player_id or sees(state, player_id, ship.position)


## Son souffle se voit un peu plus loin qu'elle. Harponnée, elle fuit son chasseur :
## seuls ceux qui le voient la voient aussi, sinon elle dirait où il est. Sous l'eau,
## seul celui qui la poursuit la suit encore.
static func sees_whale(state: Match, player_id: int, whale: Whale) -> bool:
	if not sees(state, player_id, whale.position, state.balance.whale_blow_distance):
		return false
	var hunter: Ship = state.ships.get(whale.hunter_id)
	if hunter != null:
		return sees_ship(state, player_id, hunter)
	return not whale.is_under or state.ships.values().any(func(ship: Ship) -> bool:
		return ship.owner_id == player_id and ship.hunt_target_id == whale.id
	)


## Vrai s'il voit la baleine elle-même en surface, pas seulement son souffle.
static func sees_whale_well(state: Match, player_id: int, whale: Whale) -> bool:
	return (
		not whale.is_under and sees(state, player_id, whale.position)
		and sees_whale(state, player_id, whale)
	)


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


## Dès qu'une partie de sa zone est à portée de vue, ou qu'une unité du joueur est dedans.
static func sees_storm(state: Match, player_id: int, storm: Storm) -> bool:
	var outline := PackedVector2Array()
	for lookout: Vector3 in _lookouts(state, player_id):
		var place := Vector2(lookout.x, lookout.y)
		if not _within(storm.position, place, lookout.z + storm.radius):
			continue
		if storm.covers(place) or _within(storm.position, place, lookout.z):
			return true
		if outline.is_empty():
			outline = storm.outline(STORM_POINTS)
		for index: int in outline.size():
			if _within(Geometry2D.get_closest_point_to_segment(
				place, outline[index - 1], outline[index]
			), place, lookout.z):
				return true
	return false


## Seulement les morceaux à portée de vue : ils n'indiquent pas où est le navire.
static func seen_trails(state: Match, player_id: int) -> Array[WakeTrail]:
	var seen: Array[WakeTrail] = []
	seen.assign(_in_sight(state, player_id, state.wake_trails))
	return seen


## Parmi `pieces`, qui ont toutes une `position`, celles à portée de vue du joueur.
static func _in_sight(state: Match, player_id: int, pieces: Array) -> Array:
	if pieces.is_empty():
		return []
	# Des centaines de morceaux à trier par vue : on ne cherche ce qui
	# voit qu'une fois, et le dernier qui a vu un morceau voit souvent le suivant.
	var places := PackedVector2Array()
	var ranges := PackedFloat32Array()
	for lookout: Vector3 in _lookouts(state, player_id):
		places.append(Vector2(lookout.x, lookout.y))
		ranges.append(lookout.z ** 2)
	var seen: Array = []
	var last: int = 0
	for piece: RefCounted in pieces:
		var point: Vector2 = piece.get(&"position")
		if last < places.size() and places[last].distance_squared_to(point) <= ranges[last]:
			seen.append(piece)
			continue
		for index: int in places.size():
			if places[index].distance_squared_to(point) <= ranges[index]:
				seen.append(piece)
				last = index
				break
	return seen


## Place et portée de tout ce qui voit pour ce joueur, à cette heure.
static func _lookouts(state: Match, player_id: int) -> PackedVector3Array:
	var light: float = DayCycle.vision_share(state.balance, state.time)
	var found := PackedVector3Array()
	for ship: Ship in state.ships.values():
		if ship.owner_id == player_id:
			found.append(_lookout(ship.position, state.balance.ship_vision_of(ship) * light))
	for port: Port in state.ports.values():
		if port.owner_id == player_id:
			found.append(_lookout(port.position, state.balance.port_vision * light))
			var lit: Vector3 = Lighthouse.light_of(state.balance, port)
			if lit.z > 0.0:
				found.append(lit)
	for unit: Soldiers in state.soldiers.values():
		if unit.owner_id == player_id and not unit.is_aboard():
			found.append(_lookout(unit.position, state.balance.soldiers_vision * light))
	return found


static func _lookout(place: Vector2, reach: float) -> Vector3:
	return Vector3(place.x, place.y, reach)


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
