class_name ConvoySystem
extends GameSystem
## Navires sans joueur des quêtes maritimes. Un convoi traverse la carte d'un bord à
## l'autre ; un galion rejoint le port du joueur, guetté par des corsaires. Ce système
## choisit leur cap : le reste, tirs compris, suit les règles de tous les navires. Ils ne
## tirent que sur qui les a attaqués, et rien ne tire sur eux sans ordre.

const MAX_TRIES: int = 40
## Part du bord où une route peut commencer ou finir, loin des coins.
const EDGE_SHARE: float = 0.7
## Écart entre deux navires de la file, et place de l'escorte sur son flanc.
const FILE_GAP: float = 28.0
const ESCORT_GAP: float = 24.0
## Un navire à cette distance de sa sortie quitte la carte.
const EXIT_DISTANCE: float = 8.0


## La quête est acceptée : ses navires prennent la mer, et le joueur connaît leur route.
static func send(state: Match, quest: Quest, player_id: int) -> void:
	var kind: QuestKind = state.balance.quest_kind(quest.kind_id)
	if kind.goal not in [QuestKind.Goal.INTERCEPT, QuestKind.Goal.ESCORT]:
		return
	var convoy := Convoy.new()
	convoy.id = state.new_id()
	convoy.quest_id = quest.id
	convoy.player_id = player_id
	convoy.goal = kind.goal
	state.convoys[convoy.id] = convoy
	if kind.goal == QuestKind.Goal.INTERCEPT:
		_send_convoy(state, convoy, quest)
	else:
		_send_galleon(state, convoy, quest)


## Vrai si un tir décidé sans le joueur doit épargner ce navire : un navire sans joueur
## n'est l'ennemi que de qui l'a attaqué, et des corsaires s'il est leur proie.
## `shooter` : null pour un port ou des soldats.
static func is_spared(state: Match, owner_id: int, shooter: Ship, target: Ship) -> bool:
	if Neutral.is_neutral(owner_id) and Neutral.is_neutral(target.owner_id):
		return shooter.convoy_id != target.convoy_id
	if Neutral.is_neutral(target.owner_id):
		var attacked: Convoy = state.convoys.get(target.convoy_id)
		return attacked != null and not attacked.is_foe(target.owner_id, owner_id)
	if Neutral.is_neutral(owner_id):
		var own: Convoy = state.convoys.get(shooter.convoy_id)
		return own != null and not own.is_foe(owner_id, target.owner_id)
	return false


## Vrai si ce navire est le galion que ce joueur doit mener à bon port.
static func is_protege(state: Match, player_id: int, ship: Ship) -> bool:
	var convoy: Convoy = state.convoys.get(ship.convoy_id)
	return (
		convoy != null and convoy.goal == QuestKind.Goal.ESCORT
		and convoy.player_id == player_id and ship.id in convoy.merchant_ids
	)


## Ce joueur a touché ce navire, ou va le faire : le camp du navire se défend.
static func provoke(state: Match, target: Ship, player_id: int) -> void:
	var convoy: Convoy = state.convoys.get(target.convoy_id)
	if convoy != null and state.players.has(player_id):
		convoy.add_foe(target.owner_id, player_id)
		target.last_foe_id = player_id


## Coulé ou pris. `winner_id` : le joueur à qui on le doit, ou 0.
static func lose(state: Match, ship: Ship, winner_id: int) -> void:
	var convoy: Convoy = state.convoys.get(ship.convoy_id)
	if convoy == null:
		return
	convoy.forget(ship.id)
	ship.convoy_id = 0
	if convoy.goal == QuestKind.Goal.INTERCEPT and winner_id == convoy.player_id:
		_advance(state, convoy)


func tick(state: Match, _delta: float) -> void:
	for ship: Ship in state.ships.values():
		_watch(state, ship)
	for convoy: Convoy in state.convoys.values():
		if convoy.goal == QuestKind.Goal.INTERCEPT:
			_lead_convoy(state, convoy)
		else:
			_lead_galleon(state, convoy)
			_lead_corsairs(state, convoy)
		if convoy.merchant_ids.is_empty() and convoy.escort_ids.is_empty():
			_fail(state, convoy)
		if convoy.is_empty():
			state.convoys.erase(convoy.id)


## Un joueur qui arrive à portée de tir pour attaquer est déjà un ennemi.
func _watch(state: Match, ship: Ship) -> void:
	if Neutral.is_neutral(ship.owner_id):
		return
	var target_id: int = maxi(ship.attack_target_id, ship.boarding_target_id)
	var target: Ship = state.ships.get(target_id)
	if target != null and target.convoy_id != 0 and (
		ship.position.distance_to(target.position) <= state.balance.gun_reach_of(ship)
	):
		provoke(state, target, ship.owner_id)


static func _send_convoy(state: Match, convoy: Convoy, quest: Quest) -> void:
	var route: Array[Vector2] = _crossing(state)
	quest.route = PackedVector2Array(route)
	convoy.exit = route[-1]
	for _merchant: int in state.balance.convoy_merchants:
		var ship: Ship = _launch(
			state, convoy, Neutral.CONVOY, route[0], ShipClass.GALLEON, route[1]
		)
		for _load: int in state.balance.convoy_goods:
			ship.hold.append(Goods.GOLD)
		convoy.merchant_ids.append(ship.id)
	for _escort: int in state.balance.convoy_escorts:
		convoy.escort_ids.append(_launch(
			state, convoy, Neutral.CONVOY, route[0], ShipClass.FRIGATE, route[1]
		).id)


static func _send_galleon(state: Match, convoy: Convoy, quest: Quest) -> void:
	var port: Port = state.ports[quest.port_id]
	var start: Vector2 = VoyageSystem.europe_edge_point(state, port.position.y)
	var route: Array[Vector2] = [start]
	route.append_array(
		state.navigation.find_route(start, state.navigation.nearest_navigable(port.position))
	)
	quest.route = PackedVector2Array(route)
	convoy.exit = start
	var galleon: Ship = _launch(
		state, convoy, Neutral.GALLEON, start, ShipClass.GALLEON, route[1]
	)
	for _load: int in state.balance.convoy_goods:
		galleon.hold.append(Goods.GOLD)
	convoy.merchant_ids.append(galleon.id)
	convoy.add_foe(Neutral.CORSAIRS, convoy.player_id)
	for _corsair: int in state.balance.corsairs:
		var corsair: Ship = _launch(
			state, convoy, Neutral.CORSAIRS, _ambush(state, quest.route), ShipClass.NONE, start
		)
		corsair.level = state.balance.corsair_level
		convoy.corsair_ids.append(corsair.id)


## Autour de `place`, pour que les coques ne naissent pas l'une dans l'autre.
static func _launch(
	state: Match, convoy: Convoy, side: int, place: Vector2, ship_class: int, toward: Vector2
) -> Ship:
	var count: int = (
		convoy.merchant_ids.size() + convoy.escort_ids.size() + convoy.corsair_ids.size()
	)
	var offset: Vector2 = Vector2.from_angle(count * TAU / 3.0) * FILE_GAP * signf(count)
	var ship: Ship = state.add_ship(
		side, state.navigation.nearest_navigable(place + offset), place.angle_to_point(toward),
		ship_class
	)
	ship.convoy_id = convoy.id
	return ship


## Une route d'un bord au bord opposé, dont le départ est hors de vue de tous si possible.
static func _crossing(state: Match) -> Array[Vector2]:
	var area: Rect2 = state.map.bounds.grow(-state.balance.whale_edge_margin)
	var route: Array[Vector2] = []
	for _try: int in MAX_TRIES:
		var from: Vector2 = _edge_shift()
		var to: Vector2 = _edge_shift()
		if randf() < 0.5:
			from.x = -1.0
			to.x = 1.0
		else:
			from.y = -1.0
			to.y = 1.0
		if randf() < 0.5:
			from = -from
			to = -to
		var start: Vector2 = state.navigation.nearest_navigable(
			area.get_center() + area.size / 2.0 * from
		)
		var end: Vector2 = state.navigation.nearest_navigable(
			area.get_center() + area.size / 2.0 * to
		)
		route = [start]
		route.append_array(state.navigation.find_route(start, end))
		if not _is_watched(state, start):
			break
	return route


static func _edge_shift() -> Vector2:
	return Vector2(randf_range(-EDGE_SHARE, EDGE_SHARE), randf_range(-EDGE_SHARE, EDGE_SHARE))


## Sur le trajet du galion, assez loin du port pour qu'il ne les atteigne pas aussitôt.
static func _ambush(state: Match, route: PackedVector2Array) -> Vector2:
	var place: Vector2 = route[0]
	for _try: int in MAX_TRIES:
		place = state.navigation.nearest_navigable(
			point_along(route, randf_range(0.4, 0.6)) + Vector2.from_angle(randf() * TAU) * randf_range(
				0.0, state.balance.corsair_spread
			)
		)
		if not _is_watched(state, place):
			break
	return place


## Point à cette part, de 0 à 1, de la longueur d'une route.
static func point_along(route: PackedVector2Array, share: float) -> Vector2:
	var left: float = 0.0
	for index: int in route.size() - 1:
		left += route[index].distance_to(route[index + 1])
	left *= share
	for index: int in route.size() - 1:
		var length: float = route[index].distance_to(route[index + 1])
		if left <= length and length > 0.0:
			return route[index].lerp(route[index + 1], left / length)
		left -= length
	return route[-1]


static func _is_watched(state: Match, place: Vector2) -> bool:
	return state.players.keys().any(
		func(player_id: int) -> bool: return FogOfWar.sees(state, player_id, place)
	)


func _lead_convoy(state: Match, convoy: Convoy) -> void:
	var ahead: Ship = null
	for ship_id: int in convoy.merchant_ids.duplicate():
		var ship: Ship = state.ships[ship_id]
		if ahead != null:
			_follow(state, ship, ahead.position - ahead.forward() * FILE_GAP)
		elif _sail_out(state, convoy, ship):
			continue
		ahead = ship
	for index: int in range(convoy.escort_ids.size() - 1, -1, -1):
		var escort: Ship = state.ships[convoy.escort_ids[index]]
		var foe: Ship = _nearest_foe(state, convoy, escort)
		if foe != null:
			escort.attack_target_id = foe.id
			continue
		escort.attack_target_id = 0
		if convoy.merchant_ids.is_empty():
			_sail_out(state, convoy, escort)
		else:
			var lead: Ship = state.ships[convoy.merchant_ids[0]]
			var flank: Vector2 = lead.larboard() * (1.0 if index % 2 == 0 else -1.0)
			_follow(state, escort, lead.position + flank * ESCORT_GAP)


## Ennemi le plus proche que l'escorte voit, sans trop quitter ceux qu'elle garde.
func _nearest_foe(state: Match, convoy: Convoy, escort: Ship) -> Ship:
	var guarded: Vector2 = escort.position
	if not convoy.merchant_ids.is_empty():
		guarded = state.ships[convoy.merchant_ids[0]].position
	var nearest: Ship = null
	var nearest_distance: float = state.balance.escort_leash
	for ship: Ship in state.ships.values():
		if not convoy.is_foe(escort.owner_id, ship.owner_id) or ship.is_out_of_combat():
			continue
		var distance: float = guarded.distance_to(ship.position)
		if distance <= nearest_distance and FogOfWar.sees_ship(state, escort.owner_id, ship):
			nearest = ship
			nearest_distance = distance
	return nearest


func _lead_galleon(state: Match, convoy: Convoy) -> void:
	if convoy.merchant_ids.is_empty():
		return
	var galleon: Ship = state.ships[convoy.merchant_ids[0]]
	var quest: Quest = _quest_of(state, convoy)
	var port: Port = null if quest == null else state.ports.get(quest.port_id)
	# Quête abandonnée, déjà finie ou sans port où aller : il rentre en Europe.
	if convoy.has_landed or port == null or state.ports_of(convoy.player_id).is_empty():
		_sail_out(state, convoy, galleon)
	elif port.owner_id != convoy.player_id:
		# Port perdu : la quête en choisit un autre ce pas-ci, et il garde son cap d'ici là.
		return
	elif galleon.position.distance_to(port.position) <= state.balance.port_loading_range:
		convoy.has_landed = true
		galleon.hold.clear()
		_advance(state, convoy)
	else:
		_head_for(galleon, state.navigation.nearest_navigable(port.position))


## Ils savent où passe leur proie, et la chargent dès qu'ils la voient.
func _lead_corsairs(state: Match, convoy: Convoy) -> void:
	var prey: Ship = null
	if not convoy.merchant_ids.is_empty() and not convoy.has_landed:
		prey = state.ships[convoy.merchant_ids[0]]
	for ship_id: int in convoy.corsair_ids.duplicate():
		var corsair: Ship = state.ships[ship_id]
		if prey == null:
			corsair.attack_target_id = 0
			_sail_out(state, convoy, corsair)
		elif FogOfWar.sees_ship(state, corsair.owner_id, prey):
			corsair.attack_target_id = prey.id
		else:
			_head_for(corsair, prey.position)


## Vrai s'il a quitté la carte.
func _sail_out(state: Match, convoy: Convoy, ship: Ship) -> bool:
	if ship.position.distance_to(convoy.exit) <= EXIT_DISTANCE:
		convoy.forget(ship.id)
		state.ships.erase(ship.id)
		return true
	_head_for(ship, convoy.exit)
	return false


func _follow(state: Match, ship: Ship, place: Vector2) -> void:
	if ship.position.distance_to(place) > state.balance.ship_arrival_radius * 2.0:
		_head_for(ship, state.navigation.nearest_navigable(place))


func _head_for(ship: Ship, place: Vector2) -> void:
	ship.has_destination = true
	ship.destination = place


static func _quest_of(state: Match, convoy: Convoy) -> Quest:
	for quest: Quest in state.players[convoy.player_id].quests:
		if quest.id == convoy.quest_id:
			return quest
	return null


static func _advance(state: Match, convoy: Convoy) -> void:
	var quest: Quest = _quest_of(state, convoy)
	if quest != null and not quest.is_done():
		quest.progress += 1


## Plus rien à intercepter ou à défendre. Sans effet si la quête est déjà finie.
func _fail(state: Match, convoy: Convoy) -> void:
	var quest: Quest = _quest_of(state, convoy)
	if quest != null and not quest.is_done():
		QuestSystem.fail(state, state.players[convoy.player_id], quest)
