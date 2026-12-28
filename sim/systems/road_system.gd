class_name RoadSystem
extends GameSystem
## Une route relie la porte de l'entrepôt, sinon celle du Fort ou du port, à celle de chaque
## bâtiment et de chaque exploitation, dès le début de leur chantier. Une charrette apporte aux bâtiments qui en
## consomment le chargement d'une recette, d'un navire ou d'une recrue : le travail commence
## quand il est arrivé. Sans chemin à pied, il n'y a ni route ni porteurs et le bâtiment
## n'attend rien.

## Bâtiments et exploitations de la partie, pour savoir quand les routes changent.
var _layout: PackedVector3Array = []
## Murs autour de chaque port à sa dernière route.
var _walls: Dictionary[int, PackedVector3Array] = {}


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


## Vrai si une charrette irait du port à ce bâtiment, une fois bâti à cette place.
static func can_reach(
	state: Match, port: Port, building: int, place: Vector2, turn: int
) -> bool:
	var walls: PackedVector3Array = _walls_around(state, port)
	walls.append_array(Doorway.walls_of(state.map, building, place, state.balance, turn))
	return _is_reached(
		_ground_of(state, port, place), walls, _depots_of(state, port),
		Doorway.of_site(state.map, building, place, turn, state.balance)
	)


## Vrai si une charrette irait encore du port à l'une de ces portes, avec ce mur de plus.
static func can_pass(
	state: Match, port: Port, doors: Array[Doorway], wall: Vector3
) -> bool:
	var walls: PackedVector3Array = _walls_around(state, port)
	var depots: Array[Doorway] = _depots_of(state, port)
	var ground: RoadGround = _ground_of(state, port, Vector2(wall.x, wall.y))
	var was_open: bool = _is_reached(ground, walls, depots, doors)
	walls.append(wall)
	return not was_open or _is_reached(ground, walls, depots, doors)


static func _is_reached(
	ground: RoadGround, walls: PackedVector3Array, depots: Array[Doorway], doors: Array[Doorway]
) -> bool:
	ground.close_walls(walls)
	var is_reached: bool = depots.any(func(depot: Doorway) -> bool:
		return doors.any(func(door: Doorway) -> bool:
			return not ground.find_road(depot, door).is_empty()
		)
	)
	ground.open_walls()
	return is_reached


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
		for spot: ExtensionSpot in port.extension_spots:
			layout.append(Vector3(spot.place.x, spot.place.y, -port.id))
	for site: Worksite in state.worksites.values():
		if site.spot != null:
			layout.append(Vector3(site.spot.place.x, site.spot.place.y, -site.port_id))
		if site.is_new_place():
			layout.append(Vector3(site.place.x, site.place.y, -site.port_id))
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
## de chaque exploitation, debout ou en chantier.
func _trace(state: Match, port: Port) -> void:
	port.roads.clear()
	port.road_ends.clear()
	# Découper le terrain prend du temps : pas pour un port où rien n'est bâti.
	var sites: Array[Worksite] = state.worksites_of(port).filter(
		func(site: Worksite) -> bool: return site.is_new_place()
	)
	if port.buildings.is_empty() and port.opened.is_empty() and sites.is_empty():
		return
	var ground: RoadGround = _ground_of(state, port, port.position)
	for place: Vector2 in port.taken_places(sites):
		ground = _ground_of(state, port, place)
	ground.close_walls(_walls_around(state, port))
	ground.avoid(_fences_around(state, port))
	var depots: Array[Doorway] = _depots_of(state, port)
	# Aucune route ne va du dépôt à lui-même.
	var depot: int = _depot_of(state, port, sites)
	var store: int = port.buildings.find(Building.WAREHOUSE)
	if store >= 0 and PortExtension.wing_at(
		state.map, Building.WAREHOUSE, port.building_places[store]
	) == null:
		# Rien d'autre ne relie cet entrepôt à son village.
		_lay(port, ground, depots, port.position, Doorway.of_port(
			state.map, port.position, state.balance
		))
	for index: int in port.buildings.size():
		if port.buildings[index] != depot:
			_lay(port, ground, depots, port.building_places[index], Doorway.of_building(
				state.map, port, index, state.balance
			))
	for site: Worksite in sites:
		if site.kind == Worksite.Kind.BUILDING and site.building != depot:
			_lay(port, ground, depots, site.place, Doorway.of_site(
				state.map, site.building, site.place, site.turn, state.balance
			))
	for deposit: Deposit in _farms_of(state, port):
		_lay(port, ground, depots, deposit.position, Doorway.of_deposit(
			state.map, deposit, port.position
		))
	ground.open_walls()
	ground.forget()
	for porters: Porters in state.porters.values():
		if porters.port_id != port.id:
			continue
		porters.road = port.road_to(porters.place)
		if porters.road.is_empty():
			porters.is_delivered = not porters.cargo.is_empty()
			porters.step = Porters.Step.HOME
			porters.walked = 0.0


## Va à la porte principale ou, si rien n'y mène, à une autre porte du modèle, puis au plus
## proche des côtés qui n'en ont pas. Toutes les
## routes partent de la même porte du dépôt : la première route tracée la choisit.
func _lay(
	port: Port, ground: RoadGround, depots: Array[Doorway], end: Vector2, doors: Array[Doorway]
) -> void:
	for depot: Doorway in depots:
		if not port.roads.is_empty() and not port.roads[0][0].is_equal_approx(depot.place):
			continue
		var road: PackedVector2Array = ground.find_road(depot, doors[0], port.roads)
		if road.is_empty():
			road = _shortest(port, ground, depot, doors.slice(1).filter(
				func(door: Doorway) -> bool: return door.is_drawn
			))
		if road.is_empty():
			road = _shortest(port, ground, depot, doors.slice(1))
		if not road.is_empty():
			port.roads.append(road)
			port.road_ends.append(end)
			return


static func _shortest(
	port: Port, ground: RoadGround, depot: Doorway, doors: Array[Doorway]
) -> PackedVector2Array:
	var road: PackedVector2Array = []
	for door: Doorway in doors:
		var other: PackedVector2Array = ground.find_road(depot, door, port.roads)
		if road.is_empty() or (not other.is_empty() and length_of(other) < length_of(road)):
			road = other
	return road


## Portes d'où partent les routes : celles du dépôt ou, sans lui, du port.
static func _depots_of(state: Match, port: Port) -> Array[Doorway]:
	var depot: int = _depot_of(state, port, state.worksites_of(port))
	if depot == Building.NONE:
		return Doorway.of_port(state.map, port.position, state.balance)
	var index: int = port.buildings.find(depot)
	if index >= 0:
		return Doorway.of_building(state.map, port, index, state.balance)
	return Doorway.of_site(
		state.map, depot, PortExtension.place_of(state.map, port.position, depot), 0, state.balance
	)


## L'entrepôt ou, à défaut, le Fort, dès leur chantier : ils ferment la porte du port. L'entrepôt
## d'un village, posé en ville, n'en est un qu'une fois debout.
static func _depot_of(state: Match, port: Port, sites: Array[Worksite]) -> int:
	for building: int in [Building.WAREHOUSE, Building.FORT]:
		if port.has_building(building) or sites.any(func(site: Worksite) -> bool:
			return site.kind == Worksite.Kind.BUILDING and site.building == building and (
				building == Building.FORT
				or PortExtension.wing_at(state.map, building, site.place) != null
			)
		):
			return building
	return Building.NONE


## Le terrain couvre la ville et ses gisements. Un phare peut se bâtir plus loin : il est
## alors découpé de nouveau, plus grand.
static func _ground_of(state: Match, port: Port, place: Vector2) -> RoadGround:
	var ground: RoadGround = state.road_grounds.get(port.id)
	if ground == null or not ground.covers(place):
		var ends: PackedVector2Array = port.building_places.duplicate()
		ends.append(place)
		for goods: int in Goods.ALL:
			var deposit: Deposit = state.map.deposit_for(
				port.position, state.balance.harvest_range, goods
			)
			if deposit != null:
				ends.append(deposit.position)
		ground = RoadGround.new(state.map, port.position, ends)
		state.road_grounds[port.id] = ground
	return ground


## Tout ce qu'une route contourne autour de ce port, même chez un autre joueur : x et y,
## puis le rayon.
static func _walls_around(state: Match, port: Port) -> PackedVector3Array:
	var walls: PackedVector3Array = []
	var reach: float = state.balance.harvest_range + RoadGround.DEPOSIT_REACH
	var add: Callable = func(place: Vector2, radius: float) -> void:
		if place.distance_to(port.position) < reach + radius:
			walls.append(Vector3(place.x, place.y, radius))
	var close: Callable = func(building: int, place: Vector2, turn: int) -> void:
		for wall: Vector3 in Doorway.walls_of(state.map, building, place, state.balance, turn):
			add.call(Vector2(wall.x, wall.y), wall.z)
	for other: Port in state.ports.values():
		add.call(other.position, state.balance.port_radius * Doorway.QUAY)
		for index: int in other.buildings.size():
			close.call(other.buildings[index], other.building_places[index], other.building_turns[index])
		for spot: ExtensionSpot in other.extension_spots:
			add.call(spot.place, spot.radius() * Doorway.WALL)
		for deposit: Deposit in _farms_of(state, other):
			for wall: Vector3 in _farm_walls(state.map, deposit, other.position):
				add.call(Vector2(wall.x, wall.y), wall.z)
	for site: Worksite in state.worksites.values():
		if site.spot != null and site.spot not in state.ports[site.port_id].extension_spots:
			add.call(site.spot.place, site.spot.radius() * Doorway.WALL)
		if site.kind == Worksite.Kind.BUILDING:
			close.call(site.building, site.place, site.turn)
	return walls


## Les clôtures près de ce port, même chez un autre joueur : aucune route ne doit les longer ni
## passer dessous.
static func _fences_around(state: Match, port: Port) -> Array[PackedVector2Array]:
	var fences: Array[PackedVector2Array] = []
	var reach: float = state.balance.harvest_range * 2.0
	for other: Port in state.ports.values():
		if other.position.distance_to(port.position) > reach:
			continue
		for domain: FarmDomain in FarmDomain.extended_in(
			state.balance, state.map, other, state.worksites_of(other)
		):
			if domain.is_fenced():
				fences.append(domain.outline())
	return fences


static func _farm_walls(map: SeaMap, deposit: Deposit, port: Vector2) -> PackedVector3Array:
	var walls: PackedVector3Array = map.farm_yard(deposit).walls()
	if deposit.rock == Vector2.ZERO:
		walls.append_array(FarmGate.walls(deposit, map.gate_turn(deposit, port)))
	else:
		walls.append(Vector3(deposit.position.x, deposit.position.y, Doorway.FARM_WALL))
	return walls


## Gisements où ce port a une exploitation, debout ou en chantier.
static func _farms_of(state: Match, port: Port) -> Array[Deposit]:
	var opened: Array[int] = port.opened.duplicate()
	for site: Worksite in state.worksites_of(port):
		if site.kind == Worksite.Kind.EXPLOITATION:
			opened.append(site.goods)
	var farms: Array[Deposit] = []
	for goods: int in opened:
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
				balance.cart_flee_speed if porters.is_fleeing() else pace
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
