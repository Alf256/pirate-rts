class_name FishingSystem
extends GameSystem
## Les bancs de poissons, et la barque que chaque cabane de pêcheur arme à partir d'un
## certain niveau. Son joueur l'envoie suivre un banc, puis choisit quand lancer le filet. Un
## lancer réussi nourrit la colonie de la cabane. La barque ne compte pas dans la flotte ; elle
## disparaît avec sa cabane.
##
## Après un lancer, le banc plonge aussi longtemps que quand il plonge de lui-même : un
## adversaire qui voit le banc sans voir la barque n'apprend rien.

const FISH: StringName = &"fish"
const CAST: StringName = &"cast_net"
const REBUILD: StringName = &"rebuild_fishing_boat"

## Envoyés au propriétaire de la barque.
const CAUGHT: StringName = &"fish_caught"
const MISSED: StringName = &"fish_missed"
const LAUNCHED: StringName = &"fishing_boat_launched"

## La barque naît à cette distance de sa cabane, au bout du ponton.
const MOORING: float = 15.0
## Absorbe les arrondis du compte.
const DONE: float = 0.999


static func fish_order(ship_ids: Array[int], shoal_id: int) -> Order:
	return Order.create(FISH, ship_ids, Vector2.ZERO, shoal_id)


## Chaque barque lance sur le banc qu'elle suit.
static func cast_order(ship_ids: Array[int]) -> Order:
	return Order.create(CAST, ship_ids)


static func rebuild_order(port_id: int) -> Order:
	return Order.create(REBUILD, [], Vector2.ZERO, port_id)


static func has_boat_yard(balance: Balance, port: Port) -> bool:
	return port.building_level(Building.FISHING_HUT) >= balance.fishing_boat_level


## Pourquoi cette barque ne peut pas lancer son filet, ou vide. `port` : sa colonie. Le client
## s'en sert aussi, avec ce qu'il voit.
static func cast_refusal(balance: Balance, ship: Ship, shoal: FishShoal, port: Port) -> String:
	if ship.net_progress > 0.0:
		return "Le filet est déjà à l'eau"
	if shoal == null:
		return "Menez d'abord la barque à un banc : clic droit sur lui"
	if port != null and port.stock_of(Goods.FOOD) >= port.stockpile_limit(balance):
		return "Le stock de nourriture de sa colonie est plein"
	if shoal.is_under:
		return "Les poissons sont au fond : attendez qu'ils remontent"
	if ship.position.distance_to(shoal.position) > balance.net_range:
		return "Trop loin : laissez la barque s'approcher"
	return ""


## Colonie de cette barque, ou null.
static func port_of(ports: Dictionary[int, Port], ship: Ship) -> Port:
	for port: Port in ports.values():
		if port.boat_id == ship.id:
			return port
	return null


func order_types() -> Array[StringName]:
	return [FISH, CAST, REBUILD]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	if order.type == REBUILD:
		return _rebuild_rejection(state, player_id, state.ports.get(order.target_id))
	if order.ship_ids.is_empty():
		return "Aucun navire sélectionné"
	var boats: Array[int] = order.ship_ids.filter(func(id: int) -> bool:
		return state.ships[id].is_fishing_boat()
	)
	if boats.is_empty():
		return "Seule une barque de pêche peut pêcher"
	if order.type == CAST:
		var reasons: Array = boats.map(func(id: int) -> String:
			return _cast_refusal(state, state.ships[id])
		)
		return "" if "" in reasons else reasons[0]
	var shoal: FishShoal = state.shoals.get(order.target_id)
	if shoal == null or not FogOfWar.sees(state, player_id, shoal.position):
		return "Aucun banc de poissons en vue ici"
	return ""


func _rebuild_rejection(state: Match, player_id: int, port: Port) -> String:
	if port == null or port.owner_id != player_id:
		return "Ce port n'est pas à vous"
	if not has_boat_yard(state.balance, port):
		return "Il faut une cabane de pêcheur de niveau %d" % state.balance.fishing_boat_level
	if port.boat_id == 0 or state.ships.has(port.boat_id):
		return "Cette cabane a déjà sa barque"
	return Cost.refusal(state.balance, port, state.balance.fishing_boat_cost)


## Les autres navires du groupe gardent leur ordre en cours.
func apply_order(state: Match, _player_id: int, order: Order) -> void:
	if order.type == REBUILD:
		var port: Port = state.ports[order.target_id]
		Cost.pay(state.balance, port, state.balance.fishing_boat_cost)
		_launch(state, port)
		return
	for ship_id: int in order.ship_ids:
		var ship: Ship = state.ships[ship_id]
		if not ship.is_fishing_boat():
			continue
		if order.type == CAST:
			_cast(state, ship)
		elif ship.shoal_id != order.target_id:
			ship.cancel_orders()
			ship.shoal_id = order.target_id


func setup(state: Match, _config: MatchConfig) -> void:
	for place: Vector2 in FishShoal.places_of(state.balance, state.map):
		add_shoal(state, place)


## Pose un banc en surface.
static func add_shoal(state: Match, place: Vector2) -> FishShoal:
	var shoal := FishShoal.new()
	shoal.id = state.new_id()
	shoal.home = place
	shoal.position = place
	shoal.phase_left = _surface_time(state.balance)
	state.shoals[shoal.id] = shoal
	return shoal


func tick(state: Match, delta: float) -> void:
	for port: Port in state.ports.values():
		_keep_boat(state, port)
	for shoal: FishShoal in state.shoals.values():
		_swim(state, shoal, delta)
	for ship: Ship in state.ships.values():
		if ship.is_fishing_boat() and ship.shoal_id != 0:
			_follow(state, ship, delta)


## Une barque sans cabane, ou dont la colonie a changé de mains, n'existe plus.
func _keep_boat(state: Match, port: Port) -> void:
	var boat: Ship = state.ships.get(port.boat_id)
	var has_yard: bool = has_boat_yard(state.balance, port)
	if boat != null and (not has_yard or boat.owner_id != port.owner_id):
		state.ships.erase(boat.id)
		port.boat_id = 0
	elif not has_yard:
		port.boat_id = 0
	if has_yard and port.boat_id == 0:
		_launch(state, port)


func _launch(state: Match, port: Port) -> void:
	var hut: Vector2 = port.building_places[port.buildings.find(Building.FISHING_HUT)]
	var heading: float = Doorway.heading_of(state.map, Building.FISHING_HUT, hut)
	var place: Vector2 = state.navigation.nearest_navigable(
		hut + Vector2.from_angle(heading) * MOORING
	)
	var boat: Ship = state.add_ship(port.owner_id, place, heading, ShipClass.FISHING_BOAT)
	port.boat_id = boat.id
	state.emit_event(MatchEvent.create(LAUNCHED, {
		"position": place, "port_name": port.port_name,
	}), [port.owner_id])


func _cast_refusal(state: Match, ship: Ship) -> String:
	return cast_refusal(
		state.balance, ship, state.shoals.get(ship.shoal_id), port_of(state.ports, ship)
	)


func _cast(state: Match, ship: Ship) -> void:
	if not _cast_refusal(state, ship).is_empty():
		return
	var shoal: FishShoal = state.shoals[ship.shoal_id]
	ship.net_place = shoal.position
	ship.net_chance = state.balance.net_chance_from(ship, shoal)
	# Dès cet instant, tous ceux qui voient la barque voient le filet.
	ship.net_progress = 0.001


## Elle approche du banc, ou attend que son filet remonte.
func _follow(state: Match, ship: Ship, delta: float) -> void:
	var shoal: FishShoal = state.shoals[ship.shoal_id]
	if ship.net_progress > 0.0:
		ship.has_destination = false
		ship.net_progress += delta / state.balance.net_time
		if ship.net_progress >= DONE:
			_haul(state, ship, shoal)
		return
	ship.has_destination = (
		ship.position.distance_to(shoal.position) > state.balance.net_approach
	)
	ship.destination = state.navigation.nearest_navigable(shoal.position)


func _haul(state: Match, ship: Ship, shoal: FishShoal) -> void:
	ship.net_progress = 0.0
	_dive(state.balance, shoal)
	var port: Port = port_of(state.ports, ship)
	var room: int = port.stockpile_limit(state.balance) - port.stock_of(Goods.FOOD)
	var food: int = mini(state.balance.net_food, room)
	if food <= 0 or randf() >= ship.net_chance:
		state.emit_event(MatchEvent.create(MISSED), [ship.owner_id])
		return
	for _load: int in food:
		port.add_goods(Goods.FOOD)
	state.emit_event(MatchEvent.create(CAUGHT, {
		"position": ship.position, "food": food, "port_name": port.port_name,
	}), [ship.owner_id])


## Il ne plonge pas pendant qu'un filet l'entoure.
func _swim(state: Match, shoal: FishShoal, delta: float) -> void:
	var balance: Balance = state.balance
	var turn: float = shoal.id * 2.4 + state.time * balance.shoal_speed / balance.shoal_roaming
	shoal.position = shoal.home + Vector2.from_angle(turn) * balance.shoal_roaming
	shoal.phase_left -= delta
	if shoal.phase_left > 0.0 or _is_netted(state, shoal):
		return
	if shoal.is_under:
		shoal.is_under = false
		shoal.phase_left = _surface_time(balance)
	else:
		_dive(balance, shoal)


func _is_netted(state: Match, shoal: FishShoal) -> bool:
	return state.ships.values().any(func(ship: Ship) -> bool:
		return ship.shoal_id == shoal.id and ship.net_progress > 0.0
	)


static func _dive(balance: Balance, shoal: FishShoal) -> void:
	shoal.is_under = true
	shoal.phase_left = randf_range(balance.shoal_dive_min, balance.shoal_dive_max)


static func _surface_time(balance: Balance) -> float:
	return randf_range(balance.shoal_surface_min, balance.shoal_surface_max)
