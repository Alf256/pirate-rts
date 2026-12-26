class_name RoadSystem
extends GameSystem
## Une route relie la porte de l'entrepôt, ou du port s'il n'y en a pas, à celle de chaque
## bâtiment et de chaque exploitation. Une charrette apporte aux bâtiments qui en
## consomment le chargement d'une recette, d'un navire ou d'une recrue : le travail commence
## quand il est arrivé. Sans chemin à pied, il n'y a ni route ni porteurs et le bâtiment
## n'attend rien.

## Bâtiments et exploitations de la partie, pour savoir quand les routes changent.
var _layout: PackedVector3Array = []
## Murs autour de chaque port à sa dernière route.
var _walls: Dictionary[int, PackedVector3Array] = {}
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
	var has_changed: bool = false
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
	var layout: PackedVector3Array = _layout_of(state)
	if has_changed or layout != _layout:
		_layout = layout
		for port: Port in state.ports.values():
			var walls: PackedVector3Array = _walls_around(state, port)
			if has_changed or walls != _walls.get(port.id):
				_walls[port.id] = walls
				_trace(state, port)
	for porters: Porters in state.porters.values():
		_walk(state.balance, porters, delta)


static func _layout_of(state: Match) -> PackedVector3Array:
	var layout: PackedVector3Array = LandNavigation.obstacles_of(state)
	for port: Port in state.ports.values():
		for goods: int in port.opened:
			layout.append(Vector3(port.id, goods, 0.0))
	return layout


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


## Refait les routes de ce port, de la porte de l'entrepôt à celle de chaque bâtiment et
## de chaque exploitation.
func _trace(state: Match, port: Port) -> void:
	port.roads.clear()
	port.road_ends.clear()
	# Découper le terrain prend du temps : pas pour un port où rien n'est bâti.
	if port.buildings.is_empty() and port.opened.is_empty():
		return
	var ground: RoadGround = _ground_of(state, port)
	ground.close_walls(_walls_around(state, port))
	var depots: Array[Doorway] = Doorway.of_port(state.map, port.position, state.balance)
	var warehouse: int = port.buildings.find(Building.WAREHOUSE)
	if warehouse >= 0:
		depots = Doorway.of_building(state.map, port, warehouse, state.balance)
	for index: int in port.buildings.size():
		if index != warehouse:
			_lay(port, ground, depots, port.building_places[index], Doorway.of_building(
				state.map, port, index, state.balance
			))
	for deposit: Deposit in _farms_of(state, port):
		_lay(port, ground, depots, deposit.position, Doorway.of_deposit(
			state.map, deposit, port.position
		))
	ground.open_walls()
	for porters: Porters in state.porters.values():
		if porters.port_id != port.id:
			continue
		porters.road = port.road_to(porters.place)
		if porters.road.is_empty():
			porters.is_delivered = not porters.cargo.is_empty()
			porters.step = Porters.Step.HOME
			porters.walked = 0.0


## Va à la porte principale ou, si rien n'y mène, à la plus proche des autres. Toutes les
## routes partent de la même porte du dépôt : la première route tracée la choisit.
func _lay(
	port: Port, ground: RoadGround, depots: Array[Doorway], end: Vector2, doors: Array[Doorway]
) -> void:
	for depot: Doorway in depots:
		if not port.roads.is_empty() and not port.roads[0][0].is_equal_approx(depot.place):
			continue
		var road: PackedVector2Array = ground.find_road(depot, doors[0], port.roads)
		if road.is_empty():
			for door: Doorway in doors.slice(1):
				var other: PackedVector2Array = ground.find_road(depot, door, port.roads)
				if road.is_empty() or (not other.is_empty() and length_of(other) < length_of(road)):
					road = other
		if not road.is_empty():
			port.roads.append(road)
			port.road_ends.append(end)
			return


func _ground_of(state: Match, port: Port) -> RoadGround:
	if not _grounds.has(port.id):
		var deposits: Array[Deposit] = []
		for goods: int in Goods.ALL:
			var deposit: Deposit = state.map.deposit_for(
				port.position, state.balance.harvest_range, goods
			)
			if deposit != null:
				deposits.append(deposit)
		_grounds[port.id] = RoadGround.new(state.map, port.position, deposits)
	return _grounds[port.id]


## Tout ce qu'une route contourne autour de ce port, même chez un autre joueur : x et y,
## puis le rayon.
static func _walls_around(state: Match, port: Port) -> PackedVector3Array:
	var walls: PackedVector3Array = []
	var reach: float = state.balance.harvest_range + RoadGround.DEPOSIT_REACH
	var add: Callable = func(place: Vector2, radius: float) -> void:
		if place.distance_to(port.position) < reach + radius:
			walls.append(Vector3(place.x, place.y, radius))
	for other: Port in state.ports.values():
		add.call(other.position, state.balance.port_radius * Doorway.QUAY)
		for place: Vector2 in other.building_places:
			add.call(place, state.balance.building_radius * Doorway.WALL)
		for deposit: Deposit in _farms_of(state, other):
			for wall: Vector3 in _farm_walls(state.map, deposit, other.position):
				add.call(Vector2(wall.x, wall.y), wall.z)
	return walls


static func _farm_walls(map: SeaMap, deposit: Deposit, port: Vector2) -> PackedVector3Array:
	var walls: PackedVector3Array = map.farm_yard(deposit).walls()
	if deposit.rock == Vector2.ZERO:
		walls.append_array(FarmGate.walls(deposit, map.gate_turn(deposit, port)))
	else:
		walls.append(Vector3(deposit.position.x, deposit.position.y, Doorway.FARM_WALL))
	return walls


## Gisements où ce port a bâti une exploitation.
static func _farms_of(state: Match, port: Port) -> Array[Deposit]:
	var farms: Array[Deposit] = []
	for goods: int in port.opened:
		var deposit: Deposit = state.map.deposit_for(
			port.position, state.balance.harvest_range, goods
		)
		if deposit != null:
			farms.append(deposit)
	return farms


func _walk(balance: Balance, porters: Porters, delta: float) -> void:
	porters.shelter_time = maxf(porters.shelter_time - delta, 0.0)
	if porters.road.is_empty():
		return
	var length: float = length_of(porters.road)
	var pace: float = balance.cart_speed_of(porters.owner_id)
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
	porters.position = point_at(porters.road, porters.walked)


static func length_of(road: PackedVector2Array) -> float:
	var total: float = 0.0
	for index: int in range(1, road.size()):
		total += road[index - 1].distance_to(road[index])
	return total


## Point de la route à cette distance du dépôt.
static func point_at(road: PackedVector2Array, distance: float) -> Vector2:
	for index: int in range(1, road.size()):
		var stretch: float = road[index - 1].distance_to(road[index])
		if distance <= stretch:
			return road[index - 1].move_toward(road[index], distance)
		distance -= stretch
	return road[-1]
