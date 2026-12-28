class_name SoldiersSystem
extends GameSystem
## Une caserne recrute l'unité de soldats de son camp et, à partir du niveau 2, son unité
## spéciale. Elle marche là où le joueur l'envoie,
## embarque sur un navire proche d'une plage et débarque sur une autre. Un navire perdu
## emporte ceux qu'il porte.

const RECRUIT: StringName = &"recruit_soldiers"
const RECRUIT_SPECIAL: StringName = &"recruit_special_soldiers"
const MOVE: StringName = &"move_soldiers"
const EMBARK: StringName = &"embark_soldiers"
const LAND: StringName = &"land_soldiers"
const RUN: StringName = &"run_soldiers"

const RECRUITING: String = "Une charrette apporte déjà l'équipement d'une recrue"

## Autour d'un point visé, là où l'on cherche une place où marcher.
const AIM_REACH: float = 20.0


## Dans la caserne de ce port.
static func recruit_order(port_id: int) -> Order:
	return Order.create(RECRUIT, [], Vector2.ZERO, port_id)


static func recruit_special_order(port_id: int) -> Order:
	return Order.create(RECRUIT_SPECIAL, [], Vector2.ZERO, port_id)


static func move_order(soldiers_id: int, target: Vector2) -> Order:
	return Order.create(MOVE, [], target, soldiers_id)


static func embark_order(soldiers_id: int, ship_id: int) -> Order:
	return Order.create(EMBARK, [ship_id], Vector2.ZERO, soldiers_id)


## Ils courent jusqu'au bout de l'ordre qu'ils viennent de recevoir : aller, attaquer ou embarquer.
static func run_order(soldiers_id: int) -> Order:
	return Order.create(RUN, [], Vector2.ZERO, soldiers_id)


## Les navires vont à la plage la plus proche, y débarquent leurs soldats, qui marchent
## ensuite jusqu'au point visé.
static func land_order(ship_ids: Array[int], target: Vector2) -> Order:
	return Order.create(LAND, ship_ids, target)


func order_types() -> Array[StringName]:
	return [RECRUIT, RECRUIT_SPECIAL, MOVE, EMBARK, LAND, RUN]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	state.land.set_obstacles(LandNavigation.obstacles_of(state))
	match order.type:
		RECRUIT, RECRUIT_SPECIAL:
			return _recruit_rejection(state, player_id, order)
		LAND:
			return _land_rejection(state, order)
	var soldiers: Soldiers = state.soldiers.get(order.target_id)
	if soldiers == null or soldiers.owner_id != player_id:
		return "Ces soldats ne sont pas à vous"
	if soldiers.is_aboard():
		return "Ces soldats sont en mer : débarquez-les d'abord"
	if order.type == RUN:
		return ""
	if order.type == EMBARK:
		return _embark_rejection(state, soldiers, order)
	var place: Vector2 = state.land.nearest_walkable(order.target, AIM_REACH)
	if place == LandNavigation.NOWHERE:
		return "Les soldats ne peuvent pas aller là"
	if route_to(state, soldiers, place).is_empty():
		return "Aucun chemin à pied : il faut un navire"
	return ""


func apply_order(state: Match, player_id: int, order: Order) -> void:
	match order.type:
		RECRUIT, RECRUIT_SPECIAL:
			var port: Port = state.ports[order.target_id]
			var player: Player = state.players[player_id]
			var price: Dictionary[int, int] = _price(state, player, port, order.type)
			port.recruit_order = order.type
			_save(state.balance, player, port, order.type)
			port.recruit_payment = Cost.pay(state.balance, port, price)
			if order.type == RECRUIT:
				player.free_recruits -= int(Barracks.is_recruit_free(state.balance, player, port))
			player.troop.count -= _marmosets_for(state, port)
			RoadSystem.send(state, port, Barracks.kind_for(state.balance, player_id), price)
			_muster(state, port)
		LAND:
			for ship_id: int in order.ship_ids:
				if not state.soldiers_aboard(ship_id).is_empty():
					_sail_to_beach(state, state.ships[ship_id], order.target)
		MOVE:
			state.soldiers[order.target_id].stop()
			send(
				state, state.soldiers[order.target_id],
				state.land.nearest_walkable(order.target, AIM_REACH)
			)
		RUN:
			# L'ordre d'avant a pu être refusé : ils ne bougent pas.
			var runners: Soldiers = state.soldiers[order.target_id]
			runners.is_running = runners.has_destination or runners.target_id != 0
		EMBARK:
			var ship: Ship = state.ships[order.ship_ids[0]]
			state.soldiers[order.target_id].stop()
			send(state, state.soldiers[order.target_id], _beach_beside(state, ship.position))
			state.soldiers[order.target_id].boarding_ship_id = ship.id


## Passe après les naufrages, les captures et les départs en Europe.
func tick(state: Match, delta: float) -> void:
	var recruiting: Array[Port] = state.ports.values().filter(
		func(port: Port) -> bool: return port.is_recruiting()
	)
	if state.soldiers.is_empty() and recruiting.is_empty():
		return
	state.land.set_obstacles(LandNavigation.obstacles_of(state))
	for port: Port in recruiting:
		if Barracks.is_in(state.balance, port):
			_muster(state, port)
		else:
			cancel_recruit(state, port)
	for soldiers: Soldiers in state.soldiers.values():
		if soldiers.is_aboard():
			_travel(state, soldiers)
		else:
			var pace: float = state.balance.soldiers_run_factor if soldiers.is_running else 1.0
			pace *= lerpf(1.0, state.balance.hollow_speed, soldiers.cover)
			_walk(state, soldiers, state.balance.soldiers_speed_of(soldiers) * pace * delta)
	for ship: Ship in state.ships.values():
		if ship.is_landing and not ship.has_destination:
			# Arrivé sans avoir pu débarquer.
			ship.is_landing = false


## La caserne ou le port est perdu : la recrue est remboursée au port.
static func cancel_recruit(state: Match, port: Port) -> void:
	state.players[port.owner_id].troop.count += _marmosets_for(state, port)
	Cost.give_back(port, port.recruit_payment)
	port.recruit_payment = {}
	port.recruit_order = &""


## Ouistitis de la troupe qui partent avec la recrue qu'attend ce port.
static func _marmosets_for(state: Match, port: Port) -> int:
	if port.recruit_order != RECRUIT_SPECIAL or (
		state.players[port.owner_id].faction != Faction.ISLANDER
	):
		return 0
	return state.balance.marmosets_per_trainer


## La recrue sort de la caserne une fois son équipement arrivé.
func _muster(state: Match, port: Port) -> void:
	var building: int = Barracks.kind_for(state.balance, port.owner_id)
	var place: Vector2 = exit_of(state, port)
	if RoadSystem.is_awaited(state, port, building) or place == LandNavigation.NOWHERE:
		return
	var weapon: int = -1
	if port.recruit_order == RECRUIT_SPECIAL:
		weapon = SoldiersWeapon.special_of(state.players[port.owner_id].faction)
	var recruit: Soldiers = state.add_soldiers(port.owner_id, place, weapon)
	recruit.home_port_id = port.id
	recruit.gain_experience(state.balance, Barracks.recruit_experience(state.balance, port))
	port.recruit_payment = {}
	port.recruit_order = &""
	RoadSystem.release(state, port, building)


## Unités du joueur, à terre comme en mer.
static func count_of(soldiers: Dictionary[int, Soldiers], player_id: int) -> int:
	var count: int = 0
	for unit: Soldiers in soldiers.values():
		count += int(unit.owner_id == player_id)
	return count


## Une recrue qui attend son équipement a déjà sa place.
static func has_room(state: Match, player_id: int) -> bool:
	var coming: int = 0
	for port: Port in state.ports_of(player_id):
		coming += int(port.is_recruiting())
	return count_of(state.soldiers, player_id) + coming < state.balance.max_soldiers_of(player_id)


static func full_text(balance: Balance, player_id: int) -> String:
	return "%d unités de soldats au maximum" % balance.max_soldiers_of(player_id)


func _recruit_rejection(state: Match, player_id: int, order: Order) -> String:
	var port: Port = state.ports.get(order.target_id)
	if port == null or port.owner_id != player_id:
		return "Ce port n'est pas à vous"
	if not Barracks.is_in(state.balance, port):
		return Barracks.advice(state.balance, player_id)
	if order.type == RECRUIT_SPECIAL and not Barracks.trains_special(state.balance, port):
		return "Améliorez d'abord ce bâtiment au niveau %d" % (
			state.balance.special_unit_level_of(player_id)
		)
	if port.is_recruiting():
		return RECRUITING
	if not has_room(state, player_id):
		return full_text(state.balance, player_id)
	var refusal: String = Cost.refusal(
		state.balance, port,
		_price(state, state.players[player_id], port, order.type)
	)
	if not refusal.is_empty():
		return refusal
	if order.type == RECRUIT_SPECIAL and state.players[player_id].faction == Faction.ISLANDER:
		refusal = state.players[player_id].troop.lack(
			state.farm_carts, player_id, state.balance.marmosets_per_trainer
		)
		if not refusal.is_empty():
			return refusal
	if exit_of(state, port) == LandNavigation.NOWHERE:
		return "Pas de place à terre devant ce bâtiment"
	return ""


## Une recrue offerte par un abordage n'épargne rien.
func _save(balance: Balance, player: Player, port: Port, type: StringName) -> void:
	if type == RECRUIT_SPECIAL:
		Barracks.save_on(balance, port, balance.special_unit_costs[SoldiersWeapon.special_of(player.faction)])
	elif not Barracks.is_recruit_free(balance, player, port):
		Barracks.save_on(balance, port, Barracks.full_price(balance, player.faction))


func _price(state: Match, player: Player, port: Port, type: StringName) -> Dictionary[int, int]:
	if type == RECRUIT_SPECIAL:
		return Barracks.special_price(state.balance, player, port)
	return Barracks.recruit_price(state.balance, player, port)


func _embark_rejection(state: Match, soldiers: Soldiers, order: Order) -> String:
	if order.ship_ids.size() != 1:
		return "Choisissez un seul navire"
	var ship: Ship = state.ships[order.ship_ids[0]]
	if ship.is_raft:
		return "Un radeau ne transporte pas de soldats"
	if ship.is_fishing_boat():
		return "Une barque de pêche ne transporte pas de soldats"
	if ship.is_protected:
		return "Ce navire de secours n'est pas encore arrivé"
	if not state.soldiers_aboard(ship.id).is_empty():
		return "Ce navire porte déjà des soldats"
	for other: Soldiers in state.soldiers.values():
		if other != soldiers and other.boarding_ship_id == ship.id:
			return "D'autres soldats vont embarquer sur ce navire"
	var beach: Vector2 = _beach_beside(state, ship.position)
	if beach == LandNavigation.NOWHERE:
		return "Approchez d'abord ce navire d'une plage"
	if route_to(state, soldiers, beach).is_empty():
		return "Ce navire est près d'une autre terre"
	return ""


func _land_rejection(state: Match, order: Order) -> String:
	if order.ship_ids.all(
		func(id: int) -> bool: return state.soldiers_aboard(id).is_empty()
	):
		return "Aucun soldat à bord"
	if landing_beach(state, order.target) == LandNavigation.NOWHERE:
		return "Pas de plage près d'ici"
	return ""


## Devant la caserne de ce port, qui doit en avoir une.
static func exit_of(state: Match, port: Port) -> Vector2:
	return state.land.nearest_walkable(
		Barracks.place_of(state.balance, port),
		Barracks.radius_of(state.balance, port) + AIM_REACH
	)


## Un bâtiment a pu s'élever autour d'eux : le chemin part de la place libre voisine.
static func route_to(state: Match, soldiers: Soldiers, place: Vector2) -> Array[Vector2]:
	var start: Vector2 = state.land.nearest_walkable(soldiers.position, AIM_REACH)
	var route: Array[Vector2] = state.land.find_route(start, place)
	if start != soldiers.position and not route.is_empty():
		route.push_front(start)
	return route


## Change leur route, sans toucher à leurs autres ordres.
static func send(state: Match, soldiers: Soldiers, place: Vector2) -> void:
	soldiers.halt()
	soldiers.route = route_to(state, soldiers, place)
	soldiers.known_obstacles = LandNavigation.obstacles_of(state)
	soldiers.has_destination = not soldiers.route.is_empty()
	soldiers.destination = place


func _walk(state: Match, soldiers: Soldiers, distance: float) -> void:
	var ship: Ship = state.ships.get(soldiers.boarding_ship_id)
	if soldiers.boarding_ship_id != 0 and not _waits_for(state, soldiers, ship):
		soldiers.stop()
	if not soldiers.has_destination:
		return
	if soldiers.known_obstacles != LandNavigation.obstacles_of(state):
		_find_another_way(state, soldiers)
	while distance > 0.0 and not soldiers.route.is_empty():
		var step: float = minf(distance, soldiers.position.distance_to(soldiers.route[0]))
		soldiers.position = soldiers.position.move_toward(soldiers.route[0], step)
		distance -= step
		if soldiers.position == soldiers.route[0]:
			soldiers.route.pop_front()
	if soldiers.route.is_empty():
		soldiers.halt()
		# Une poursuite reprend en courant.
		soldiers.is_running = soldiers.is_running and soldiers.target_id != 0
		if ship != null:
			soldiers.stop()
			soldiers.ship_id = ship.id
			soldiers.position = ship.position


## Le navire est toujours au joueur, et toujours devant la plage où ils vont.
func _waits_for(state: Match, soldiers: Soldiers, ship: Ship) -> bool:
	return (
		ship != null and ship.owner_id == soldiers.owner_id and not ship.is_raft
		and ship.position.distance_to(soldiers.destination) <= state.balance.landing_range
	)


## Un nouveau bâtiment coupe peut-être le chemin.
func _find_another_way(state: Match, soldiers: Soldiers) -> void:
	var place: Vector2 = soldiers.destination
	if not state.land.is_walkable(place):
		place = state.land.nearest_walkable(place, AIM_REACH)
	if place == LandNavigation.NOWHERE:
		soldiers.stop()
		return
	send(state, soldiers, place)
	if not soldiers.has_destination:
		soldiers.stop()


## Les soldats partagent le sort de leur navire. En Europe, ils l'attendent à bord.
func _travel(state: Match, soldiers: Soldiers) -> void:
	if state.voyages.has(soldiers.ship_id):
		return
	var ship: Ship = state.ships.get(soldiers.ship_id)
	if ship == null or ship.owner_id != soldiers.owner_id:
		state.soldiers.erase(soldiers.id)
		return
	soldiers.position = ship.position
	if not ship.is_landing:
		return
	if ship.position.distance_to(ship.landing_beach) > state.balance.landing_range:
		return
	soldiers.ship_id = 0
	soldiers.position = ship.landing_beach
	var target: Vector2 = ship.landing_target
	ship.cancel_orders()
	var place: Vector2 = state.land.nearest_walkable(target, AIM_REACH)
	if place != LandNavigation.NOWHERE:
		send(state, soldiers, place)


func _sail_to_beach(state: Match, ship: Ship, target: Vector2) -> void:
	ship.cancel_orders()
	ship.landing_beach = landing_beach(state, target)
	ship.landing_target = target
	ship.is_landing = true
	ship.destination = state.navigation.nearest_navigable(ship.landing_beach)
	ship.has_destination = true


## Plage d'où l'on rejoint un navire arrêté là, ou `NOWHERE`.
func _beach_beside(state: Match, ship_position: Vector2) -> Vector2:
	return state.land.nearest_walkable(ship_position, state.balance.landing_range, true)


## Plage la plus proche du point visé où un navire peut approcher, ou `NOWHERE`.
static func landing_beach(state: Match, target: Vector2) -> Vector2:
	var coast: Vector2 = state.map.closest_coast_point(target)
	var beach: Vector2 = state.land.nearest_walkable(
		coast, state.balance.beach_search_range, true
	)
	if beach == LandNavigation.NOWHERE:
		return beach
	var sea: Vector2 = state.navigation.nearest_navigable(beach)
	return beach if sea.distance_to(beach) <= state.balance.landing_range else LandNavigation.NOWHERE
