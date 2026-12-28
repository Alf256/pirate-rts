class_name MovementSystem
extends GameSystem
## Un navire avance toujours dans l'axe de sa coque et tourne à vitesse limitée.
## Il contourne les îles. Pour déplacer un navire, un autre système n'a qu'à
## changer sa destination : le chemin est recalculé ici.

const MOVE: StringName = &"move"

## Part de la vitesse gardée dans un virage serré. Le cercle de virage reste
## ainsi plus petit que le rayon d'arrivée : un navire ne tourne pas sans fin
## autour de sa destination.
const MIN_TURNING_SPEED: float = 0.1
const MAX_FORMATION_RINGS: int = 8


static func move_order(ship_ids: Array[int], target: Vector2) -> Order:
	return Order.create(MOVE, ship_ids, target)


func order_types() -> Array[StringName]:
	return [MOVE]


func rejection_for(_state: Match, _player_id: int, order: Order) -> String:
	return "Aucun navire sélectionné" if order.ship_ids.is_empty() else ""


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	var places: Array[Vector2] = _formation(state, order.target, order.ship_ids.size())
	for index: int in order.ship_ids.size():
		var ship: Ship = state.ships[order.ship_ids[index]]
		ship.cancel_orders()
		ship.has_destination = true
		ship.destination = places[index]


func tick(state: Match, delta: float) -> void:
	for ship: Ship in state.ships.values():
		# Une baleine amarrée ou une ancre le retient : il partira ensuite.
		if ship.has_destination and ship.flensing == null and ship.anchor <= 0.0:
			_sail(state, ship, delta)
		if not ship.has_destination and ship.flensing == null and ship.anchor <= 0.0:
			_present_flank(state, ship, delta)


func _sail(state: Match, ship: Ship, delta: float) -> void:
	var balance: Balance = state.balance
	if _needs_new_route(balance, ship):
		_plan_route(state, ship)
	while ship.position.distance_to(ship.route[0]) <= balance.ship_arrival_radius:
		ship.route.pop_front()
		if ship.route.is_empty():
			ship.has_destination = false
			return
	ship.route[0] = Avoidance.free_waypoint(state, ship)
	var to_target: Vector2 = ship.route[0] - ship.position
	var cruise: float = balance.ship_speed * balance.factor_of(ship, &"speed")
	var way: Vector2 = Avoidance.steer(state, ship, to_target, cruise)
	if ship.route.size() > 1 and not way.is_equal_approx(to_target.normalized()):
		# Écarté de sa route, il ne revient pas en arrière chercher un cap déjà passé.
		if state.navigation.is_clear(ship.position, ship.route[1]):
			ship.route.pop_front()
	var turn_rate: float = balance.ship_turn_rate * balance.factor_of(ship, &"turn_rate")
	ship.heading = rotate_toward(ship.heading, way.angle(), turn_rate * delta)
	var alignment: float = ship.forward().dot(way)
	var speed: float = cruise * maxf(alignment, MIN_TURNING_SPEED)
	speed *= 1.0 + balance.level_speed_of(ship)
	if ship.has_cargo:
		speed *= balance.loaded_speed_factor
	if ship.is_raft:
		speed = balance.raft_speed * maxf(alignment, MIN_TURNING_SPEED)
	speed *= StormSystem.speed_factor(state, ship.position)
	speed *= WindSystem.speed_factor(state, ship.forward())
	if Lighthouse.is_slowed(balance, state.ports, ship):
		speed *= 1.0 - balance.wreckers_light_slowdown
	speed *= MerchantConvoy.speed_factor(state, ship)
	if ship.rigging_time_left > 0.0:
		speed *= 1.0 - ship.rigging_loss
	var next: Vector2 = ship.position + ship.forward() * minf(speed * delta, to_target.length())
	if state.navigation.is_navigable(next) or not state.navigation.is_navigable(ship.position):
		ship.position = next
	elif is_equal_approx(alignment, 1.0):
		# La dérive du virage a placé un cap devant le navire.
		_plan_route(state, ship)
	# Sinon, il finit son virage sur place avant d'avancer.


## Arrivé à sa place de combat, il tourne sur lui-même du côté le plus proche, jusqu'à ce que sa
## cible soit au milieu d'un flanc.
func _present_flank(state: Match, ship: Ship, delta: float) -> void:
	var place: Vector2
	if ship.is_bombarding:
		place = ship.bombard_place
	elif ship.attack_target_id < 0:
		var whale: Whale = state.whales.get(ship.attack_target_id)
		if whale == null:
			return
		place = whale.position
	else:
		var target: Ship = state.ships.get(maxi(ship.attack_target_id, ship.boarding_target_id))
		if target == null or ship.boarding_elapsed > 0.0:
			return
		place = target.position
	var side: Vector2 = ship.larboard() if ship.is_larboard_of(place) else -ship.larboard()
	var turn_rate: float = state.balance.ship_turn_rate * state.balance.factor_of(ship, &"turn_rate")
	ship.heading = rotate_toward(
		ship.heading, ship.heading + side.angle_to(place - ship.position), turn_rate * delta
	)


## Une destination mobile, comme une cible attaquée, change à chaque pas. Tant
## qu'une île la masque, le détour n'est recalculé que si elle a vraiment bougé.
func _needs_new_route(balance: Balance, ship: Ship) -> bool:
	if ship.route.size() <= 1:
		return ship.route.is_empty() or ship.route_destination != ship.destination
	var shift: float = ship.route_destination.distance_to(ship.destination)
	return shift > balance.ship_arrival_radius


func _plan_route(state: Match, ship: Ship) -> void:
	ship.route = state.navigation.find_route(ship.position, ship.destination)
	ship.route_destination = ship.destination


## Une place par navire, en anneaux autour du point visé et du même côté des îles.
func _formation(state: Match, target: Vector2, count: int) -> Array[Vector2]:
	var center: Vector2 = state.navigation.nearest_navigable(target)
	var places: Array[Vector2] = [center]
	for ring: int in range(1, MAX_FORMATION_RINGS + 1):
		for index: int in ring * 6:
			if places.size() >= count:
				return places
			var offset := Vector2.from_angle(TAU * index / (ring * 6))
			var place: Vector2 = center + offset * ring * state.balance.formation_spacing
			if state.navigation.is_clear(center, place):
				places.append(place)
	while places.size() < count:
		places.append(center)
	return places
