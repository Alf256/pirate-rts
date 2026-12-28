class_name BombardSystem
extends GameSystem
## Un navire pilonne un point de la terre : il s'en approche, présente un flanc et tire bordée
## après bordée. Les boulets se dispersent, creusent le sol, brisent les arbres et fauchent les
## soldats, amis compris.

const BOMBARD: StringName = &"bombard"

## Les canons d'un flanc ne partent pas tous ensemble : boulets tirés à chaque pas.
const BALLS_PER_STEP: int = 2
## Part de sa portée où le navire vient se placer.
const CLOSE_SHARE: float = 0.8


## Un boulet qui va partir.
class Ball:
	extends RefCounted
	var from: Vector2
	var target: Vector2
	var scatter: float


var _balls: Array[Ball] = []


static func bombard_order(ship_ids: Array[int], target: Vector2) -> Order:
	return Order.create(BOMBARD, ship_ids, target)


func order_types() -> Array[StringName]:
	return [BOMBARD]


func rejection_for(state: Match, _player_id: int, order: Order) -> String:
	if order.ship_ids.is_empty():
		return "Aucun navire sélectionné"
	if state.map.height_at(order.target) <= 0.0:
		return "Visez un point à terre"
	var ships: Array[Ship] = []
	for ship_id: int in order.ship_ids:
		ships.append(state.ships[ship_id])
	var refusal: String = AttackSystem.unarmed_refusal(ships)
	if not refusal.is_empty():
		return refusal
	if ships.all(func(ship: Ship) -> bool: return _station(state, ship, order.target) == Vector2.INF):
		return "Trop loin dans les terres pour ces canons"
	return ""


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	for ship_id: int in order.ship_ids:
		var ship: Ship = state.ships[ship_id]
		var station: Vector2 = _station(state, ship, order.target)
		if ship.is_out_of_combat() or not ship.is_armed() or station == Vector2.INF:
			continue
		ship.cancel_orders()
		ship.is_bombarding = true
		ship.bombard_place = order.target
		ship.has_destination = station != ship.position
		ship.destination = station
		# À l'ancre, il ne la lève que s'il doit tourner.
		if not has_target(state, ship):
			ship.is_anchoring = false


func tick(state: Match, _delta: float) -> void:
	for ship: Ship in state.ships.values():
		if not ship.is_bombarding:
			continue
		if ship.is_out_of_combat() or not ship.is_armed():
			ship.is_bombarding = false
			MagazineSystem.warn(state, ship)
			continue
		# Son attitude de tir vaut aussi pour la terre.
		var stance: int = FireStance.of(state, ship)
		if ship.has_destination or stance == FireStance.HOLD or (
			stance == FireStance.ON_COMMAND and not ship.is_fire_ordered
		):
			continue
		for to_larboard: bool in [true, false]:
			if _is_ready(ship, to_larboard) and _bears(state, ship, to_larboard):
				_fire(state, ship, to_larboard)
	for index: int in mini(BALLS_PER_STEP, _balls.size()):
		_land(state, _balls.pop_front() as Ball)


## Vrai si un ordre de tir ferait partir au moins un flanc sur la terre.
static func can_fire(state: Match, ship: Ship) -> bool:
	return has_target(state, ship) and not ship.has_destination and [true, false].any(
		func(side: bool) -> bool: return _is_ready(ship, side) and _bears(state, ship, side)
	)


## Vrai si un flanc, chargé ou non, porte le point qu'il pilonne.
static func has_target(state: Match, ship: Ship) -> bool:
	return ship.is_bombarding and ship.is_armed() and [true, false].any(
		func(side: bool) -> bool: return _bears(state, ship, side)
	)


static func _is_ready(ship: Ship, to_larboard: bool) -> bool:
	var reload: float = ship.larboard_reload if to_larboard else ship.starboard_reload
	return reload <= BroadsideSystem.RELOAD_MARGIN


## Où le navire se place pour tirer là, ou l'infini si c'est hors d'atteinte.
static func _station(state: Match, ship: Ship, target: Vector2) -> Vector2:
	var reach: float = state.balance.gun_reach_of(ship)
	if ship.position.distance_to(target) <= reach and (
		LineOfFire.is_over_ground(state, ship.position, target)
	):
		return ship.position
	for place: Vector2 in [
		state.navigation.nearest_navigable(
			target + target.direction_to(ship.position) * reach * CLOSE_SHARE
		),
		state.navigation.nearest_navigable(target),
	]:
		# Il s'arrête un peu avant.
		if place.distance_to(target) + state.balance.ship_arrival_radius <= reach and (
			LineOfFire.is_over_ground(state, place, target)
		):
			return place
	return Vector2.INF


static func _bears(state: Match, ship: Ship, to_larboard: bool) -> bool:
	return (
		state.balance.flank_covers(ship, ship.bombard_place, to_larboard)
		and ship.position.distance_to(ship.bombard_place) <= state.balance.gun_reach_of(ship)
		and LineOfFire.is_over_ground(state, ship.position, ship.bombard_place)
	)


func _fire(state: Match, ship: Ship, to_larboard: bool) -> void:
	var balance: Balance = state.balance
	if to_larboard:
		ship.larboard_reload = balance.gun_reload_time_of(ship)
	else:
		ship.starboard_reload = balance.gun_reload_time_of(ship)
	var distance: float = ship.position.distance_to(ship.bombard_place)
	var broadside: Dictionary[int, int] = balance.broadside_of(ship)
	var count: int = 0
	for gun: int in broadside:
		var reach: float = balance.gun_reach(ship, gun)
		if distance > reach:
			continue
		for _shot: int in broadside[gun]:
			if not ship.is_armed():
				break
			ship.add_shots(ship.loaded_ammo(), -1)
			ship.powder -= 1
			count += 1
			var ball := Ball.new()
			ball.from = ship.position
			ball.target = ship.bombard_place
			ball.scatter = lerpf(balance.bombard_scatter.x, balance.bombard_scatter.y, distance / reach)
			_balls.append(ball)
	state.emit_event(MatchEvent.create(BroadsideSystem.FIRED, {
		"ship_id": ship.id, "from": ship.position,
		"flank": ship.larboard() if to_larboard else -ship.larboard(), "count": count,
	}), FogOfWar.witnesses(state, [ship.position], [ship.owner_id]))


func _land(state: Match, ball: Ball) -> void:
	var place: Vector2 = GroundSystem.strike(state, ball.from, ball.target, ball.scatter)
	for unit: Soldiers in state.soldiers.values():
		if not unit.is_aboard() and unit.position.distance_to(place) <= state.balance.bombard_blast:
			LandCombatSystem.hit_from_afar(state, unit, state.balance.bombard_soldiers_hit)
