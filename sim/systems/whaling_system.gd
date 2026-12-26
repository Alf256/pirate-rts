class_name WhalingSystem
extends GameSystem
## Les baleines et leur chasse. Elles naissent au large, en bancs, à une place qui ne
## dépend d'aucun navire. Un baleinier envoyé sur l'une d'elles la suit et la harponne dès
## qu'il est à portée. Elle ne réagit qu'à ses harpons, et une baleine harponnée n'est
## montrée qu'à ceux qui voient son chasseur : elle ne trahit donc jamais un navire.

const HUNT: StringName = &"hunt"

## Envoyés au propriétaire du baleinier.
const CAUGHT: StringName = &"whale_caught"
const ESCAPED: StringName = &"whale_escaped"

const MAX_TRIES: int = 200
## Une baleine regarde la mer à cette distance devant elle, pour éviter les côtes.
const LOOK_AHEAD: float = 30.0
## Un banc de cachalots avance par pas de cette durée : chercher la côte coûte cher.
const DRIFT_STEP: float = 1.0

var _last_id: int = 0


static func hunt_order(ship_ids: Array[int], whale_id: int) -> Order:
	return Order.create(HUNT, ship_ids, Vector2.ZERO, whale_id)


func order_types() -> Array[StringName]:
	return [HUNT]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	if order.ship_ids.is_empty():
		return "Aucun navire sélectionné"
	var whalers: Array[int] = order.ship_ids.filter(func(id: int) -> bool:
		return state.ships[id].ship_class == ShipClass.WHALER
	)
	if whalers.is_empty():
		return "Seul un baleinier peut chasser la baleine"
	var whale: Whale = state.whales.get(order.target_id)
	if whale == null or not FogOfWar.sees_whale(state, player_id, whale):
		return "La baleine a plongé"
	if whale.hunter_id != 0 and whale.hunter_id not in whalers:
		return "Un autre baleinier la harponne déjà"
	if whalers.all(func(id: int) -> bool: return not state.ships[id].has_room(state.balance)):
		return "La cale est pleine"
	return ""


## Les autres navires du groupe, et les baleiniers pleins, gardent leur ordre en cours.
func apply_order(state: Match, _player_id: int, order: Order) -> void:
	for ship_id: int in order.ship_ids:
		var ship: Ship = state.ships[ship_id]
		if (
			ship.ship_class == ShipClass.WHALER and ship.has_room(state.balance)
			and ship.hunt_target_id != order.target_id
		):
			ship.cancel_orders()
			ship.hunt_target_id = order.target_id


func tick(state: Match, delta: float) -> void:
	if state.map.has_weather:
		_populate(state, delta)
		_drift(state, delta)
	_bring_back(state, delta)
	for ship: Ship in state.ships.values():
		if ship.hunt_target_id != 0:
			_chase(state, ship)
	for whale: Whale in state.whales.values():
		if whale.hunter_id != 0:
			_harpoon(state, whale, delta)
		if state.whales.has(whale.id):
			_breathe(state.balance, whale, delta)
			_swim(state, whale, delta)


## Pose un banc en surface.
func add_pod(state: Match, place: Vector2, breed: int, count: int) -> WhalePod:
	var pod := WhalePod.new()
	pod.breed = breed
	pod.home = place
	state.pods.append(pod)
	for _index: int in count:
		var whale := Whale.new()
		_last_id -= 1
		whale.id = _last_id
		whale.breed = breed
		whale.phase_left = _surface_time(state.balance)
		_join(state, whale, pod)
	return pod


static func members(state: Match, pod: WhalePod) -> Array[Whale]:
	var found: Array[Whale] = []
	for whale: Whale in state.whales.values():
		if whale.pod == pod:
			found.append(whale)
	return found


## Elle prend la première place libre autour du milieu du banc. Toutes nagent de concert :
## même cap, chacune à sa place, donc elles ne se croisent pas.
func _join(state: Match, whale: Whale, pod: WhalePod) -> void:
	var taken: Array[Whale] = members(state, pod)
	for index: int in state.balance.whale_pod_max:
		whale.slot = (
			Vector2.from_angle(TAU * index / state.balance.whale_pod_max)
			* state.balance.whale_slot_distance
		)
		if taken.all(func(other: Whale) -> bool: return other.slot != whale.slot):
			break
	whale.pod = pod
	whale.home = pod.home + whale.slot
	whale.position = whale.home
	whale.heading = randf() * TAU
	for other: Whale in taken:
		var beside: Vector2 = other.position - other.slot + whale.slot
		if other.hunter_id == 0 and state.navigation.is_navigable(beside):
			whale.position = beside
			whale.heading = other.heading
			break
	state.whales[whale.id] = whale


## Un banc vide disparaît, et un autre naît plus tard. Ceux qui n'ont pas trouvé de place
## réessaient au pas suivant.
func _populate(state: Match, delta: float) -> void:
	var balance: Balance = state.balance
	state.pods.assign(state.pods.filter(func(pod: WhalePod) -> bool:
		return not members(state, pod).is_empty()
	))
	for index: int in state.pods_due.size():
		state.pods_due[index] -= delta
	while state.pods.size() + state.pods_due.size() < balance.whale_pods:
		state.pods_due.append(0.0 if _last_id == 0 else balance.whale_return_time)
	for index: int in range(state.pods_due.size() - 1, -1, -1):
		if state.pods_due[index] <= 0.0:
			var place: Variant = _open_sea_place(state)
			if place != null:
				state.pods_due.remove_at(index)
				add_pod(
					state, place as Vector2, _rarest_breed(state),
					randi_range(balance.whale_pod_min, balance.whale_pod_max)
				)


## Celle qui a le moins de bancs : les trois races vivent toujours sur la carte.
func _rarest_breed(state: Match) -> int:
	var breeds: Array[int] = WhaleBreed.ALL.duplicate()
	breeds.shuffle()
	var rarest: int = breeds[0]
	for breed: int in breeds:
		if _pods_of(state, breed).size() < _pods_of(state, rarest).size():
			rarest = breed
	return rarest


func _pods_of(state: Match, breed: int) -> Array[WhalePod]:
	return state.pods.filter(func(pod: WhalePod) -> bool: return pod.breed == breed)


## Les cachalots vont vers la tempête la plus proche. Tous les joueurs la voient : leur
## trajet ne leur apprend rien.
func _drift(state: Match, delta: float) -> void:
	for pod: WhalePod in state.pods:
		pod.drift_wait -= delta
		if pod.breed != WhaleBreed.SPERM or pod.drift_wait > 0.0:
			continue
		pod.drift_wait = DRIFT_STEP
		var storm: Storm = _nearest_storm(state, pod.home)
		if storm == null or (
			storm.position.distance_to(pod.home) <= state.balance.pod_storm_distance
		):
			continue
		var toward: float = pod.home.angle_to_point(storm.position)
		for turn: float in [0.0, PI / 4.0, -PI / 4.0, PI / 2.0, -PI / 2.0]:
			var next: Vector2 = pod.home + (
				Vector2.from_angle(toward + turn) * state.balance.pod_drift_speed * DRIFT_STEP
			)
			if _is_open_sea(state, next):
				pod.home = next
				break
		for whale: Whale in members(state, pod):
			whale.home = pod.home + whale.slot


func _nearest_storm(state: Match, place: Vector2) -> Storm:
	var nearest: Storm = null
	for storm: Storm in state.storms.values():
		if nearest == null or (
			storm.position.distance_to(place) < nearest.position.distance_to(place)
		):
			nearest = storm
	return nearest


## Une baleine qui a fui remonte loin de là, dans un banc de sa race qui a de la place,
## ou seule.
func _bring_back(state: Match, delta: float) -> void:
	for whale: Whale in state.whales_away.duplicate():
		whale.away_left -= delta
		if whale.away_left > 0.0:
			continue
		var fled_from: Vector2 = whale.position
		var pods: Array[WhalePod] = _pods_of(state, whale.breed).filter(func(pod: WhalePod) -> bool:
			return (
				pod.home.distance_to(fled_from) >= state.balance.whale_away_distance
				and members(state, pod).size() < state.balance.whale_pod_max
			)
		)
		if pods.is_empty():
			var place: Variant = _open_sea_place(state, fled_from, state.balance.whale_away_distance)
			if place == null:
				continue
			pods.append(add_pod(state, place as Vector2, whale.breed, 0))
		state.whales_away.erase(whale)
		whale.is_under = true
		whale.phase_left = _dive_time(state.balance)
		_join(state, whale, pods.pick_random() as WhalePod)


## `far_from` : la place est au moins à `distance` de ce point.
func _open_sea_place(
	state: Match, far_from: Vector2 = Vector2.ZERO, distance: float = 0.0
) -> Variant:
	var area: Rect2 = state.map.bounds.grow(-state.balance.whale_edge_margin)
	for _try: int in MAX_TRIES:
		var place: Vector2 = area.position + area.size * Vector2(randf(), randf())
		if place.distance_to(far_from) < distance or state.pods.any(func(pod: WhalePod) -> bool:
			return pod.home.distance_to(place) < state.balance.whale_spacing
		):
			continue
		if _is_open_sea(state, place):
			return place
	return null


func _is_open_sea(state: Match, place: Vector2) -> bool:
	var balance: Balance = state.balance
	if not state.map.bounds.grow(-balance.whale_edge_margin).has_point(place):
		return false
	if state.map.is_land(place):
		return false
	return state.map.islands.is_empty() or (
		state.map.closest_coast_point(place).distance_to(place) >= balance.whale_coast_distance
	)


func _chase(state: Match, ship: Ship) -> void:
	var whale: Whale = state.whales.get(ship.hunt_target_id)
	var is_taken: bool = whale != null and whale.hunter_id not in [0, ship.id]
	if whale == null or is_taken or not FogOfWar.sees_whale(state, ship.owner_id, whale):
		# Il va jusqu'au dernier endroit où il l'a vue.
		ship.hunt_target_id = 0
		return
	var distance: float = ship.position.distance_to(whale.position)
	ship.has_destination = distance > state.balance.whale_approach
	ship.destination = state.navigation.nearest_navigable(whale.position)
	if whale.hunter_id == 0 and not whale.is_under and distance <= state.balance.harpoon_range:
		whale.hunter_id = ship.id
		whale.time_loose = 0.0
		whale.phase_left = state.balance.whale_flight_surface_time


func _harpoon(state: Match, whale: Whale, delta: float) -> void:
	var balance: Balance = state.balance
	var hunter: Ship = state.ships.get(whale.hunter_id)
	if hunter == null:
		_let_go(state, whale, 0)
		return
	if hunter.hunt_target_id != whale.id or (
		hunter.position.distance_to(whale.position) > balance.harpoon_range
	):
		whale.time_loose += delta
		if whale.time_loose >= balance.whale_escape_time:
			_let_go(state, whale, hunter.owner_id)
		return
	whale.time_loose = 0.0
	whale.progress += delta / balance.whale_hunt_time
	# La marge absorbe les arrondis du compte.
	if whale.progress > 0.999:
		_catch(state, whale, hunter)


## Elle plonge, disparaît de la carte et en sort plus méfiante.
func _let_go(state: Match, whale: Whale, player_id: int) -> void:
	for ship: Ship in state.ships.values():
		if ship.hunt_target_id == whale.id:
			ship.hunt_target_id = 0
			ship.has_destination = false
	whale.hunter_id = 0
	whale.progress = 0.0
	whale.time_loose = 0.0
	whale.pod = null
	whale.escapes += 1
	whale.level = state.balance.whale_level(whale.escapes)
	whale.away_left = state.balance.whale_away_time
	state.whales.erase(whale.id)
	state.whales_away.append(whale)
	if player_id != 0:
		state.emit_event(MatchEvent.create(ESCAPED), [player_id])


## Ce qui ne tient pas dans la cale est perdu.
func _catch(state: Match, whale: Whale, hunter: Ship) -> void:
	var taken: Array[int] = []
	for goods: int in state.balance.whale_goods(whale):
		if hunter.has_room(state.balance):
			hunter.hold.append(goods)
			taken.append(goods)
	state.whales.erase(whale.id)
	hunter.hunt_target_id = 0
	hunter.has_destination = false
	state.emit_event(MatchEvent.create(CAUGHT, {
		"breed": whale.breed, "oil": taken.count(Goods.WHALE_OIL), "food": taken.count(Goods.FOOD),
	}), [hunter.owner_id])
	QuestSystem.advance(state, hunter.owner_id, QuestKind.Goal.WHALE)


## Harponnée, elle plonge plus souvent, mais jamais longtemps.
func _breathe(balance: Balance, whale: Whale, delta: float) -> void:
	whale.phase_left -= delta
	if whale.phase_left > 0.0:
		return
	whale.is_under = not whale.is_under
	if whale.hunter_id != 0:
		whale.phase_left = (
			balance.whale_flight_dive_time if whale.is_under else balance.whale_flight_surface_time
		)
	else:
		whale.phase_left = _dive_time(balance) if whale.is_under else _surface_time(balance)


func _swim(state: Match, whale: Whale, delta: float) -> void:
	var balance: Balance = state.balance
	var speed: float = balance.whale_speed
	var turn: float = balance.whale_turn_rate
	var wanted: float = whale.heading + PI / 2.0
	if whale.position.distance_to(whale.home) > balance.whale_roaming:
		wanted = whale.position.angle_to_point(whale.home)
	var hunter: Ship = state.ships.get(whale.hunter_id)
	if hunter != null:
		speed = balance.whale_flight_speed
		turn = balance.whale_flight_turn_rate
		wanted = hunter.position.angle_to_point(whale.position)
	wanted = _clear_heading(state, whale.position, wanted)
	whale.heading = rotate_toward(whale.heading, wanted, turn * delta)
	var next: Vector2 = whale.position + Vector2.from_angle(whale.heading) * speed * delta
	if state.navigation.is_navigable(next):
		whale.position = next


## Le cap libre le plus proche de celui voulu.
func _clear_heading(state: Match, from: Vector2, wanted: float) -> float:
	for step: int in 5:
		for side: float in [1.0, -1.0]:
			var heading: float = wanted + side * step * PI / 4.0
			if state.navigation.is_navigable(from + Vector2.from_angle(heading) * LOOK_AHEAD):
				return heading
	return wanted


func _surface_time(balance: Balance) -> float:
	return randf_range(balance.whale_surface_min, balance.whale_surface_max)


func _dive_time(balance: Balance) -> float:
	return randf_range(balance.whale_dive_min, balance.whale_dive_max)
