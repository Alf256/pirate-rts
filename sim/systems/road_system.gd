class_name RoadSystem
extends GameSystem
## Une route de terre relie l'entrepôt, ou le port s'il n'y en a pas, à chaque bâtiment
## qui consomme des ressources. Deux porteurs y apportent le chargement d'une recette,
## d'un navire ou d'une recrue : le travail commence quand il est arrivé.
## Sans chemin à pied, il n'y a ni route ni porteurs et le bâtiment n'attend rien.

## Un mur occupe cette part du rayon : une route s'y arrête, et une ruelle entre deux
## bâtiments voisins laisse passer les porteurs.
const WALL: float = 0.75
## De même pour le port, dont le quai est plus étroit que la place qu'il réserve.
const QUAY: float = 0.6

var _obstacles: PackedVector3Array = []
## Le sol autour de chaque port, découpé à sa première route.
var _grounds: Dictionary[int, RoadGround] = {}


## Envoie ce chargement, déjà payé, à ce bâtiment.
static func send(state: Match, port: Port, building: int, cargo: Dictionary[int, int]) -> void:
	var porters: Porters = state.porters_for(port, building)
	if porters != null:
		porters.cargo = cargo.duplicate()
		porters.is_delivered = porters.road.is_empty()


## Vrai tant que des porteurs apportent de quoi commencer.
static func is_awaited(state: Match, port: Port, building: int) -> bool:
	var porters: Porters = state.porters_for(port, building)
	return porters != null and porters.is_supplying()


## Le travail est fini ou annulé : les porteurs sont libres.
static func release(state: Match, port: Port, building: int) -> void:
	var porters: Porters = state.porters_for(port, building)
	if porters != null:
		porters.unload()


func tick(state: Match, delta: float) -> void:
	var obstacles: PackedVector3Array = LandNavigation.obstacles_of(state)
	var has_changed: bool = obstacles != _obstacles
	_obstacles = obstacles
	for porters: Porters in state.porters.values():
		var port: Port = state.ports[porters.port_id]
		if port.owner_id != porters.owner_id or port.building_at(porters.place) < 0:
			_give_back(port, porters)
			state.porters.erase(porters.id)
			has_changed = true
	for port: Port in state.ports.values():
		for index: int in port.buildings.size():
			var building: int = port.buildings[index]
			if Building.is_supplied(building) and state.porters_for(port, building) == null:
				_hire(state, port, building, port.building_places[index])
				has_changed = true
	if has_changed:
		for port: Port in state.ports.values():
			_trace(state, port)
	for porters: Porters in state.porters.values():
		_walk(state.balance, porters, delta)


func _hire(state: Match, port: Port, building: int, place: Vector2) -> void:
	var porters := Porters.new()
	porters.id = state.new_id()
	porters.owner_id = port.owner_id
	porters.port_id = port.id
	porters.building = building
	porters.place = place
	state.porters[porters.id] = porters


## Le port a payé la recette d'un atelier perdu : elle revient à son stock. Un navire ou
## une recrue se rembourse avec sa commande.
func _give_back(port: Port, porters: Porters) -> void:
	if porters.building not in Building.PRODUCTS:
		return
	for goods: int in porters.cargo:
		for _load: int in porters.cargo[goods]:
			port.add_goods(goods)


## Refait les routes de ce port autour de ses bâtiments.
func _trace(state: Match, port: Port) -> void:
	port.roads.clear()
	for porters: Porters in state.porters.values():
		if porters.port_id != port.id:
			continue
		porters.road = _road_to(state, port, porters.place, port.roads)
		if porters.road.is_empty():
			porters.is_delivered = not porters.cargo.is_empty()
			porters.step = Porters.Step.HOME
			porters.walked = 0.0
		else:
			port.roads.append(porters.road)


## `laid` : les routes déjà tracées dans ce port, que celle-ci suit quand elle peut.
func _road_to(
	state: Match, port: Port, place: Vector2, laid: Array[PackedVector2Array]
) -> PackedVector2Array:
	var balance: Balance = state.balance
	if not _grounds.has(port.id):
		_grounds[port.id] = RoadGround.new(state.map, port.position)
	var quay := Vector3(port.position.x, port.position.y, balance.port_radius * QUAY)
	var depot: Vector3 = quay
	var others: PackedVector3Array = []
	for index: int in port.buildings.size():
		var wall := Vector3(
			port.building_places[index].x, port.building_places[index].y,
			balance.building_radius * WALL
		)
		if port.buildings[index] == Building.WAREHOUSE:
			others.append(depot)
			depot = wall
		elif not port.building_places[index].is_equal_approx(place):
			others.append(wall)
	var road: PackedVector2Array = _grounds[port.id].find_road(
		Vector2(depot.x, depot.y), place, others, laid
	)
	road = _outside(road, Vector2(depot.x, depot.y), depot.z)
	road.reverse()
	road = _outside(road, place, balance.building_radius * WALL)
	road.reverse()
	return road


## Retire ce que le mur du premier bout recouvre.
static func _outside(
	road: PackedVector2Array, center: Vector2, radius: float
) -> PackedVector2Array:
	# Une route qui en suit une autre commence déjà au pied du mur.
	if not road.is_empty() and road[0].distance_to(center) > radius - 0.01:
		return road
	for index: int in range(1, road.size()):
		if road[index].distance_to(center) > radius:
			var inside: float = road[index - 1].distance_to(center)
			var share: float = (radius - inside) / (road[index].distance_to(center) - inside)
			var kept: PackedVector2Array = [road[index - 1].lerp(road[index], share)]
			kept.append_array(road.slice(index))
			return kept
	return []


func _walk(balance: Balance, porters: Porters, delta: float) -> void:
	porters.shelter_time = maxf(porters.shelter_time - delta, 0.0)
	if porters.road.is_empty():
		return
	var length: float = length_of(porters.road)
	var pace: float = balance.porters_speed * balance.skill_factor(porters.owner_id, &"porters_speed")
	match porters.step:
		Porters.Step.HOME:
			if porters.is_supplying() and not porters.is_fleeing():
				porters.step = Porters.Step.OUT
				porters.carried = porters.cargo.keys()[0]
		Porters.Step.OUT:
			porters.walked = minf(porters.walked + pace * delta, length)
			if porters.walked == length:
				porters.is_delivered = true
				porters.carried = Goods.NONE
				porters.step = Porters.Step.BACK
		Porters.Step.BACK:
			var speed: float = (
				balance.settlers_flee_speed if porters.is_fleeing() else pace
			)
			porters.walked = clampf(porters.walked - speed * delta, 0.0, length)
			if porters.walked == 0.0:
				porters.carried = Goods.NONE
				porters.step = Porters.Step.HOME
	porters.position = _point_at(porters.road, porters.walked)


static func length_of(road: PackedVector2Array) -> float:
	var total: float = 0.0
	for index: int in range(1, road.size()):
		total += road[index - 1].distance_to(road[index])
	return total


static func _point_at(road: PackedVector2Array, distance: float) -> Vector2:
	for index: int in range(1, road.size()):
		var stretch: float = road[index - 1].distance_to(road[index])
		if distance <= stretch:
			return road[index - 1].move_toward(road[index], distance)
		distance -= stretch
	return road[-1]
