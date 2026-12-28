extends GdUnitTestSuite
## Où l'on peut bâtir autour d'un port de la carte des Caraïbes.

var _balance := Balance.new()
var _map: SeaMap
var _port: Vector2
var _nothing: Dictionary[int, bool] = {}
var _everything: Dictionary[int, bool] = {}


func before() -> void:
	_map = CaribbeanMap.create()
	_port = _map.start_ports[0]
	for tree: int in _map.forest().near(_port, _balance.building_reach(Building.TOWER) + 20.0):
		_everything[tree] = true


func test_every_port_has_room_for_all_its_buildings_once_the_trees_are_cut() -> void:
	for port: Vector2 in _map.all_ports():
		var felled: Dictionary[int, bool] = {}
		for tree: int in _map.forest().near(port, _balance.building_reach(Building.TOWER) + 20.0):
			felled[tree] = true
		var taken: PackedVector2Array = []
		for building: int in [
			Building.SHIPYARD, Building.WAREHOUSE, Building.TOWER, Building.TOWER, Building.TOWER,
		]:
			var place: Variant = TestMaps.free_place(_balance, _map, felled, port, taken, building)
			assert_object(place).override_failure_message(
				"Pas de place pour %s au port %s" % [Building.NAMES[building], port]
			).is_not_null()
			if place != null:
				taken.append(place as Vector2)


func test_every_port_has_room_for_a_lighthouse_and_a_fishing_hut_by_the_sea() -> void:
	for port: Vector2 in _map.all_ports():
		var felled: Dictionary[int, bool] = {}
		for tree: int in _map.forest().near(port, _balance.coastal_reach + 10.0):
			felled[tree] = true
		for building: int in [Building.LIGHTHOUSE, Building.FISHING_HUT]:
			assert_object(_shore_place(port, felled, building)).override_failure_message(
				"Pas de place pour %s au port %s" % [Building.NAMES[building], port]
			).is_not_null()


## Le ponton d'une cabane de pêcheur finit au-dessus de l'eau.
func test_a_fishing_hut_stands_right_at_the_shore() -> void:
	var place: Vector2 = _shore_place(_port, _everything, Building.FISHING_HUT)
	var ahead := Vector2.from_angle(Doorway.heading_of(_map, Building.FISHING_HUT, place))
	assert_float(_map.height_at(place + ahead * _balance.fishing_shore_range)).is_less(0.0)
	assert_str(_refusal(_everything, Building.FISHING_HUT, place - ahead * 8.0)).is_not_empty()
	assert_str(_refusal(_everything, Building.FISHING_HUT, place + ahead * 8.0)).is_not_empty()


func test_standing_trees_do_not_stop_a_building() -> void:
	var place: Vector2 = _wooded_place()
	assert_str(_refusal(_nothing, Building.TOWER, place)).is_empty()
	assert_str(_refusal(_everything, Building.TOWER, place)).is_empty()


func test_the_sea_the_port_and_faraway_places_are_refused() -> void:
	var seaward: Vector2 = _map.seaward(_port).normalized()
	assert_str(_refusal(_everything, Building.TOWER, _port + seaward * 20.0)).contains("terre")
	assert_str(_refusal(_everything, Building.TOWER, _port + Vector2.ONE)).contains("Le port")
	assert_str(_refusal(_everything, Building.TOWER, _port - seaward * (_balance.building_reach(Building.TOWER) + 1.0))).contains("trop loin")


## La zone s'étend surtout vers les terres, et une charrette va jusqu'au fond.
func test_every_port_builds_far_inland() -> void:
	var state: Match = Simulation.new(
		MatchConfig.create([Faction.FRENCH], [_map.seaward(_port)], 1000, _map, [_port]), _balance
	)._state
	var port: Port = state.ports_of(1)[0]
	for spot: Vector2 in _map.all_ports():
		port.position = spot
		state.road_grounds.clear()
		var inland: Vector2 = -_map.port_plan(spot).shore.sea()
		var farthest: float = 0.0
		var places: PackedVector2Array = BuildingGround.places_around(
			spot, _balance.building_reach(Building.TOWER)
		)
		var from_farthest: Array = Array(places)
		from_farthest.sort_custom(func(one: Vector2, other: Vector2) -> bool:
			return one.dot(inland) > other.dot(inland)
		)
		for place: Vector2 in from_farthest:
			if (
				BuildingGround.rejection_for(
					_balance, _map, _nothing, spot, [], Building.TOWER, place
				).is_empty()
				and RoadSystem.can_reach(state, port, Building.TOWER, place, 0)
			):
				farthest = (place - spot).dot(inland)
				break
		# La cour d'un champ, agrandie pour son moulin, prend le fond de deux ports.
		assert_float(farthest).override_failure_message(
			"Rien ne se bâtit loin dans les terres au port %s : %d" % [spot, farthest]
		).is_greater(70.0)


func test_a_lighthouse_needs_the_shore() -> void:
	var inland: int = 0
	for place: Vector2 in BuildingGround.places_around(_port, _balance.building_reach(Building.TOWER)):
		if _refusal(_everything, Building.TOWER, place).is_empty():
			inland += int(not _refusal(_everything, Building.LIGHTHOUSE, place).is_empty())
	assert_int(inland).is_greater(0)


func _refusal(felled: Dictionary[int, bool], building: int, place: Vector2) -> String:
	return BuildingGround.rejection_for(_balance, _map, felled, _port, [], building, place)


func _wooded_place() -> Vector2:
	for place: Vector2 in BuildingGround.places_around(_port, _balance.building_reach(Building.TOWER)):
		if (
			BuildingGround.trees_on(_balance, _map, _nothing, Building.TOWER, place).size() > 1
			and _refusal(_everything, Building.TOWER, place).is_empty()
		):
			return place
	return Vector2.ZERO


## La bande de rivage est étroite : il faut chercher plus finement que `TestMaps.free_place`.
func _shore_place(port: Vector2, felled: Dictionary[int, bool], building: int) -> Variant:
	for distance: int in range(12, int(_balance.coastal_reach)):
		for angle: int in 180:
			var place: Vector2 = port + Vector2.from_angle(TAU * angle / 180.0) * distance
			if BuildingGround.rejection_for(
				_balance, _map, felled, port, [], building, place
			).is_empty():
				return place
	return null
