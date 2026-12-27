class_name Avoidance
extends RefCounted
## Évitement : un navire change un peu de cap avant de toucher un autre navire, puis reprend
## sa route. Il ne s'écarte que de ce que son joueur voit : sinon, son détour trahirait un
## navire caché. CollisionSystem garde le dernier mot si les coques se touchent quand même.

## Écarts de cap essayés, du plus petit au plus grand. À écart égal, tribord d'abord : face à
## face, chacun passe ainsi du même côté.
const TURNS: Array[float] = [0.2, -0.2, 0.4, -0.4, 0.65, -0.65, 0.95, -0.95, 1.3, -1.3]
## Distance sans côte exigée dans la direction d'un écart.
const COAST_REACH: float = 12.0
## Places essayées autour d'un navire arrêté sur un point de la route.
const DETOURS: int = 16
const DETOUR_RINGS: Array[float] = [1.0, 1.5, 2.0]
## Deux caps se coupent, au lieu de se suivre ou de se faire face, sous ce cosinus.
const CROSSING: float = 0.75


## Un navire proche, tel que ce navire le prévoit.
class Neighbour:
	extends RefCounted
	var offset: Vector2
	var velocity: Vector2
	## Distance à garder entre les deux centres.
	var room: float
	## Prévision, en secondes : courte pour celui qui a la priorité.
	var time: float


## Direction à suivre pour aller vers `to_target` sans toucher personne.
static func steer(state: Match, ship: Ship, to_target: Vector2, speed: float) -> Vector2:
	var straight: Vector2 = to_target.normalized()
	var near: Array[Neighbour] = _neighbours(state, ship, to_target, speed)
	if near.is_empty():
		return straight
	var best: Vector2 = straight
	var best_margin: float = _margin(near, straight * speed)
	if best_margin >= 0.0:
		return straight
	for turn: float in TURNS:
		var way: Vector2 = straight.rotated(turn)
		if not state.navigation.is_clear(ship.position, ship.position + way * COAST_REACH):
			continue
		var margin: float = _margin(near, way * speed)
		if margin >= 0.0:
			return way
		if margin > best_margin + 0.5:
			best = way
			best_margin = margin
	return best


## Prochain point de sa route, écarté d'un navire à l'arrêt qui l'occupe. Rien ne change si la
## place manque, ni pour la destination elle-même.
static func free_waypoint(state: Match, ship: Ship) -> Vector2:
	var point: Vector2 = ship.route[0]
	if ship.route.size() < 2:
		return point
	for other: Ship in state.ships.values():
		if other == ship or other.has_destination or other.launching != null:
			continue
		var room: float = room_between(state.balance, ship, other)
		if (
			other.position.distance_to(point) >= room
			or ship.position.distance_to(point) > state.balance.avoidance_distance
			or not FogOfWar.sees_ship(state, ship.owner_id, other)
		):
			continue
		var shortest: float = INF
		for index: int in DETOURS * DETOUR_RINGS.size():
			var place: Vector2 = other.position + Vector2.from_angle(TAU * index / DETOURS) * (
				room * DETOUR_RINGS[index / DETOURS] + 1.0
			)
			var length: float = (
				ship.position.distance_to(place) + place.distance_to(ship.route[1])
			)
			if (
				length < shortest and _passes(state, ship.position, place, other.position, room)
				and _passes(state, place, ship.route[1], other.position, room)
			):
				shortest = length
				point = place
	return point


## Vrai si ce trajet évite les côtes et laisse sa place au navire arrêté là.
static func _passes(
	state: Match, from: Vector2, to: Vector2, anchored: Vector2, room: float
) -> bool:
	var closest: Vector2 = Geometry2D.get_closest_point_to_segment(anchored, from, to)
	return closest.distance_to(anchored) >= room * 0.9 and state.navigation.is_clear(from, to)


## Ceux qu'il peut croiser bientôt. Sa cible n'en est pas : il va vers elle. Ceux qui le
## poursuivent non plus : les fuir gênerait un abordage sans que personne l'ait demandé.
static func _neighbours(
	state: Match, ship: Ship, to_target: Vector2, speed: float
) -> Array[Neighbour]:
	var balance: Balance = state.balance
	var found: Array[Neighbour] = []
	var is_last: bool = ship.route.size() <= 1
	for other: Ship in state.ships.values():
		var offset: Vector2 = other.position - ship.position
		if other == ship or offset.length() > balance.avoidance_distance or other.launching != null:
			continue
		if other.id in [ship.attack_target_id, ship.boarding_target_id]:
			continue
		if ship.id in [other.attack_target_id, other.boarding_target_id]:
			continue
		var room: float = room_between(balance, ship, other)
		# Arrêté sur la destination, pas sur un simple point de passage : il viendra se
		# ranger contre lui.
		if is_last and not other.has_destination and offset.distance_to(to_target) < room:
			continue
		if not FogOfWar.sees_ship(state, ship.owner_id, other):
			continue
		var neighbour := Neighbour.new()
		neighbour.offset = offset
		neighbour.velocity = (
			other.forward() * balance.ship_speed * balance.factor_of(other, &"speed")
			if other.has_destination and other.flensing == null else Vector2.ZERO
		)
		neighbour.room = room
		neighbour.time = (
			balance.avoidance_late_time if _has_priority(ship, other) else balance.avoidance_time
		)
		# Au-delà du prochain point, il aura changé de cap : inutile de prévoir plus loin.
		var until_turn: float = to_target.length() / speed
		neighbour.time = minf(
			neighbour.time,
			until_turn if is_last else maxf(until_turn, balance.avoidance_late_time)
		)
		found.append(neighbour)
	return found


## Routes qui se coupent : celui qui voit l'autre à bâbord garde son cap, l'autre passe
## derrière lui.
static func _has_priority(ship: Ship, other: Ship) -> bool:
	return (
		other.has_destination and ship.is_larboard_of(other.position)
		and absf(ship.forward().dot(other.forward())) < CROSSING
	)


## Place entre deux centres pour que les coques se croisent sans se toucher.
static func room_between(balance: Balance, ship: Ship, other: Ship) -> float:
	return (
		(balance.length_of(ship) + balance.length_of(other)) / 4.0
		+ (balance.beam_of(ship) + balance.beam_of(other)) / 4.0 + balance.avoidance_margin
	)


## Ce qui manque, ou reste, de la place à garder au moment le plus proche.
static func _margin(near: Array[Neighbour], velocity: Vector2) -> float:
	var worst: float = INF
	for other: Neighbour in near:
		var drift: Vector2 = other.velocity - velocity
		var closest: float = 0.0
		if drift.length_squared() > 0.01:
			closest = clampf(-other.offset.dot(drift) / drift.length_squared(), 0.0, other.time)
		# Déjà trop près mais on s'éloigne : rien à faire.
		if closest <= 0.0:
			continue
		worst = minf(worst, (other.offset + drift * closest).length() - other.room)
	return worst
