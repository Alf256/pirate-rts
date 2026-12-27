class_name WhalingSystem
extends GameSystem
## Les baleines et leur chasse. Elles naissent au large, en bancs, à une place qui ne
## dépend d'aucun navire. Un baleinier envoyé sur l'une d'elles la traque ; son joueur choisit
## quand lâcher les baleinières. Dès lors, la baleine n'est montrée qu'à ceux qui voient son
## chasseur : elle ne trahit donc jamais un navire.

const HUNT: StringName = &"hunt"
const LAUNCH: StringName = &"launch_whaleboats"

## Envoyés au propriétaire du baleinier.
const CAUGHT: StringName = &"whale_caught"
const ESCAPED: StringName = &"whale_escaped"
## Tuée au canon, elle coule et ne donne rien. Envoyé au tireur et à ceux qui la traquaient.
const KILLED: StringName = &"whale_killed"
## Une baleinière a chaviré. Envoyé à ceux qui voient l'endroit et le baleinier.
const CAPSIZED: StringName = &"whaleboat_capsized"
## À cette part du chemin entre la baleine et le navire.
const CAPSIZE_SHARE: float = 0.25

const MAX_TRIES: int = 200
## Une baleine regarde la mer à cette distance devant elle, pour éviter les côtes.
const LOOK_AHEAD: float = 30.0
## Un banc de cachalots avance par pas de cette durée : chercher la côte coûte cher.
const DRIFT_STEP: float = 1.0
## Pas entre les places essayées autour d'un port, et nombre de directions.
const NEAR_STEP: float = 20.0
const NEAR_REACH: float = 600.0
const NEAR_DIRECTIONS: int = 24

var _last_id: int = 0


static func hunt_order(ship_ids: Array[int], whale_id: int) -> Order:
	return Order.create(HUNT, ship_ids, Vector2.ZERO, whale_id)


## Chaque baleinier vise la baleine qu'il traque.
static func launch_order(ship_ids: Array[int]) -> Order:
	return Order.create(LAUNCH, ship_ids)


## Pourquoi ce baleinier ne peut pas lâcher ses baleinières sur `whale`, ou vide. Le client
## s'en sert aussi, avec ce qu'il voit.
static func launch_refusal(balance: Balance, ship: Ship, whale: Whale) -> String:
	if whale == null:
		return "Traquez d'abord une baleine : clic droit sur elle"
	if whale.hunter_id != 0:
		return (
			"Vos baleinières sont déjà parties" if whale.hunter_id == ship.id
			else "Un autre baleinier la chasse déjà"
		)
	if ship.flensing != null:
		return "Finissez de dépecer votre baleine, ou larguez-la"
	if ship.ready_boats(balance) == 0:
		return (
			"Il faut du bois à bord pour réparer une baleinière" if ship.broken_boats > 0
			else "Vos baleinières ont chaviré : attendez de les repêcher"
		)
	if not ship.has_room(balance):
		return "La cale est pleine"
	if whale.is_under:
		return "Elle est sous l'eau : attendez qu'elle remonte"
	if ship.position.distance_to(whale.position) > balance.harpoon_range:
		return "Trop loin : laissez le baleinier s'approcher"
	return ""


func order_types() -> Array[StringName]:
	return [HUNT, LAUNCH]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	if order.ship_ids.is_empty():
		return "Aucun navire sélectionné"
	var whalers: Array[int] = order.ship_ids.filter(func(id: int) -> bool:
		return state.ships[id].ship_class == ShipClass.WHALER
	)
	if whalers.is_empty():
		return "Seul un baleinier peut chasser la baleine"
	if order.type == LAUNCH:
		return _launch_rejection(state, whalers)
	var whale: Whale = state.whales.get(order.target_id)
	if whale == null or not FogOfWar.sees_whale(state, player_id, whale):
		return "La baleine a plongé"
	if whale.hunter_id != 0 and whale.hunter_id not in whalers:
		return "Un autre baleinier la chasse déjà"
	if whalers.all(func(id: int) -> bool: return not state.ships[id].has_room(state.balance)):
		return "La cale est pleine"
	return ""


## Les autres navires du groupe, et les baleiniers pleins, gardent leur ordre en cours.
func apply_order(state: Match, _player_id: int, order: Order) -> void:
	if order.type == LAUNCH:
		for ship_id: int in order.ship_ids:
			_launch(state, state.ships[ship_id])
		return
	for ship_id: int in order.ship_ids:
		var ship: Ship = state.ships[ship_id]
		if (
			ship.ship_class == ShipClass.WHALER and ship.has_room(state.balance)
			and ship.hunt_target_id != order.target_id
		):
			ship.cancel_orders()
			ship.hunt_target_id = order.target_id


## Un seul baleinier prêt suffit ; sinon, la raison du premier.
func _launch_rejection(state: Match, whalers: Array[int]) -> String:
	var reasons: Array = whalers.map(func(id: int) -> String:
		var ship: Ship = state.ships[id]
		return launch_refusal(state.balance, ship, state.whales.get(ship.hunt_target_id))
	)
	return "" if "" in reasons else reasons[0]


func _launch(state: Match, ship: Ship) -> void:
	var whale: Whale = state.whales.get(ship.hunt_target_id)
	if ship.ship_class != ShipClass.WHALER or (
		not launch_refusal(state.balance, ship, whale).is_empty()
	):
		return
	whale.hunter_id = ship.id
	whale.boats = ship.ready_boats(state.balance)
	whale.progress = 0.0
	whale.chance = state.balance.harpoon_chance(ship, whale)


func tick(state: Match, delta: float) -> void:
	if state.map.has_weather:
		_populate(state, delta)
		_drift(state, delta)
	_bring_back(state, delta)
	for ship: Ship in state.ships.values():
		_mend_boats(state.balance, ship, delta)
		if ship.hunt_target_id != 0:
			_chase(state, ship)
	for whale: Whale in state.whales.values():
		if whale.hunter_id != 0:
			_row(state, whale, delta)
		if state.whales.has(whale.id):
			_breathe(state.balance, whale, delta)
			_swim(state, whale, delta)


## Les autres bancs naissent aussitôt, comme dans une partie normale.
func setup(state: Match, config: MatchConfig) -> void:
	if not state.balance.has_whales_near_ports:
		return
	for port: Vector2 in config.start_ports:
		var place: Variant = _place_near(state, port)
		if place != null:
			add_pod(state, place as Vector2, _rarest_breed(state), state.balance.whale_pod_max)
	for _index: int in state.balance.whale_pods - state.pods.size():
		state.pods_due.append(0.0)


## La place au large la plus proche de ce port, ou null.
func _place_near(state: Match, port: Vector2) -> Variant:
	for distance: float in range(NEAR_STEP, NEAR_REACH, NEAR_STEP):
		for index: int in NEAR_DIRECTIONS:
			var place: Vector2 = port + (
				Vector2.from_angle(TAU * index / NEAR_DIRECTIONS) * distance
			)
			if _is_open_sea(state, place) and state.pods.all(func(pod: WhalePod) -> bool:
				return pod.home.distance_to(place) >= state.balance.whale_spacing
			):
				return place
	return null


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


## Les baleinières rament, puis lancent. Le navire les rappelle s'il change d'ordre.
func _row(state: Match, whale: Whale, delta: float) -> void:
	var balance: Balance = state.balance
	var hunter: Ship = state.ships.get(whale.hunter_id)
	if hunter == null or hunter.hunt_target_id != whale.id:
		_let_go(state, whale, 0 if hunter == null else hunter.owner_id)
		return
	whale.progress += delta / balance.whaleboat_time
	# La marge absorbe les arrondis du compte.
	if whale.progress < 0.999:
		return
	if randf() < whale.chance:
		_catch(state, whale, hunter)
		return
	hunter.gain_experience(balance, balance.whale_miss_experience)
	var is_capsized: bool = randf() < balance.whaleboat_capsize_chance
	if is_capsized:
		_capsize(state, whale, hunter)
	_let_go(state, whale, hunter.owner_id, is_capsized)


func _capsize(state: Match, whale: Whale, hunter: Ship) -> void:
	hunter.boats_adrift.append(state.balance.whaleboat_recovery_time)
	var place: Vector2 = whale.position.lerp(hunter.position, CAPSIZE_SHARE)
	state.emit_event(
		MatchEvent.create(CAPSIZED, {
			"position": place, "whale_id": whale.id, "owner_id": hunter.owner_id,
		}),
		FogOfWar.witnesses(state, [place, hunter.position], [hunter.owner_id])
	)


## Repêche les baleinières chavirées, puis les répare tant qu'il y a du bois à bord.
func _mend_boats(balance: Balance, ship: Ship, delta: float) -> void:
	for index: int in range(ship.boats_adrift.size() - 1, -1, -1):
		ship.boats_adrift[index] -= delta
		if ship.boats_adrift[index] <= 0.0:
			ship.boats_adrift.remove_at(index)
			ship.broken_boats += 1
	while ship.broken_boats > 0 and (
		ship.hold.count(Goods.WOOD) >= balance.whaleboat_repair_wood
	):
		for _wood: int in balance.whaleboat_repair_wood:
			ship.hold.erase(Goods.WOOD)
		ship.broken_boats -= 1


## Elle plonge, disparaît de la carte et en sort plus méfiante. `has_lost_boat` : une
## baleinière a chaviré.
func _let_go(
	state: Match, whale: Whale, player_id: int, has_lost_boat: bool = false
) -> void:
	for ship: Ship in state.ships.values():
		if ship.hunt_target_id == whale.id:
			ship.hunt_target_id = 0
			ship.has_destination = false
	whale.hunter_id = 0
	whale.boats = 0
	whale.progress = 0.0
	whale.pod = null
	whale.escapes += 1
	whale.level = state.balance.whale_level(whale.escapes)
	whale.away_left = state.balance.whale_away_time
	state.whales.erase(whale.id)
	state.whales_away.append(whale)
	if player_id != 0:
		state.emit_event(MatchEvent.create(ESCAPED, {"has_lost_boat": has_lost_boat}), [player_id])


## Il l'amarre le long de son bord : `FlensingSystem` remplit la cale.
func _catch(state: Match, whale: Whale, hunter: Ship) -> void:
	hunter.flensing = Flensing.create(state.balance, whale, hunter)
	state.whales.erase(whale.id)
	hunter.hunt_target_id = 0
	hunter.has_destination = false
	hunter.gain_experience(state.balance, state.balance.whale_catch_experience)
	var points: int = state.balance.points_of_whale(whale)
	state.add_score(hunter.owner_id, points)
	state.emit_event(MatchEvent.create(CAUGHT, {
		"position": whale.position, "points": points,
		"breed": whale.breed, "time": hunter.flensing.time,
	}), [hunter.owner_id])
	QuestSystem.advance(state, hunter.owner_id, QuestKind.Goal.WHALE)


## Une bordée l'a touchée. Morte, elle ne revient pas, et personne n'y gagne rien.
static func wound(state: Match, whale: Whale, damage: float, shooter_owner_id: int) -> void:
	whale.wounds += damage
	if whale.wounds < state.balance.whale_hull:
		return
	state.whales.erase(whale.id)
	var told: Array[int] = [shooter_owner_id]
	for ship: Ship in state.ships.values():
		if ship.hunt_target_id == whale.id and ship.owner_id not in told:
			told.append(ship.owner_id)
	state.emit_event(MatchEvent.create(KILLED, {"breed": whale.breed}), told)


## Elle ne plonge pas pendant que les baleinières rament.
func _breathe(balance: Balance, whale: Whale, delta: float) -> void:
	if whale.hunter_id != 0:
		return
	whale.phase_left -= delta
	if whale.phase_left > 0.0:
		return
	whale.is_under = not whale.is_under
	whale.phase_left = _dive_time(balance) if whale.is_under else _surface_time(balance)


func _swim(state: Match, whale: Whale, delta: float) -> void:
	var balance: Balance = state.balance
	var wanted: float = whale.heading + PI / 2.0
	if whale.position.distance_to(whale.home) > balance.whale_roaming:
		wanted = whale.position.angle_to_point(whale.home)
	wanted = _clear_heading(state, whale.position, wanted)
	whale.heading = rotate_toward(whale.heading, wanted, balance.whale_turn_rate * delta)
	var next: Vector2 = whale.position + (
		Vector2.from_angle(whale.heading) * balance.whale_speed * delta
	)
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
