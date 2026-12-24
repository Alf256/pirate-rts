class_name FogOfWar
extends RefCounted
## Dit ce que chaque joueur voit. Seuls les navires ennemis sont masqués : la
## carte, les emplacements et les ports sont connus de tous.


## Vrai si un navire ou un port du joueur voit ce point de la carte.
static func sees(state: Match, player_id: int, point: Vector2) -> bool:
	for ship: Ship in state.ships.values():
		if ship.owner_id == player_id and _within(ship.position, point, state.balance.ship_vision):
			return true
	for port: Port in state.ports.values():
		if port.owner_id == player_id and _within(port.position, point, state.balance.port_vision):
			return true
	return false


static func sees_ship(state: Match, player_id: int, ship: Ship) -> bool:
	return ship.owner_id == player_id or sees(state, player_id, ship.position)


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
