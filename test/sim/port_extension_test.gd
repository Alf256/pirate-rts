extends GdUnitTestSuite
## Ce que l'entrepôt, le chantier naval et le Fort ajoutent au port, sur la vraie carte.

## Un navire en construction sort de sa cale avec au moins cette longueur d'eau.
const SHORTEST_LAUNCH: float = 12.0
## Écart permis entre le bord du quai et celui de l'eau.
const FARTHEST_FROM_WATER: float = 4.0
## Un port s'étend sur la côte sans la couvrir.
const LONGEST_QUAY: float = 20.0
## De la porte du port au bord de la place gardée, derrière le Fort à venir.
const LONGEST_WAY_OUT: float = 13.0

var _map: SeaMap = CaribbeanMap.create()
var _balance := Balance.new()


func test_the_quay_starts_at_the_port_and_has_no_gap() -> void:
	for port: Vector2 in _map.all_ports():
		for wing: PortWing in _map.port_plan(port).wings.values():
			var edge: float = PortWing.PORT_EDGE
			for piece: StringName in wing.quay:
				assert_float(wing.middles[piece] - wing.length_of(piece) / 2.0).is_equal_approx(edge, 0.001)
				edge += wing.length_of(piece)
			assert_float(edge).is_equal_approx(wing.end(), 0.001).is_less(LONGEST_QUAY)
			assert_array(wing.quay + wing.yard).contains_exactly_in_any_order(
				PortWing.PIECES[wing.building].keys()
			)


## Au deuxième rang, une ruelle sépare les bâtiments, et une rue les sépare du quai.
func test_the_second_row_leaves_room_between_buildings() -> void:
	for port: Vector2 in _map.all_ports():
		for wing: PortWing in _map.port_plan(port).wings.values():
			var gap: float = (wing.middles[wing.yard[1]] - wing.length_of(wing.yard[1]) / 2.0) - (
				wing.middles[wing.yard[0]] + wing.length_of(wing.yard[0]) / 2.0
			)
			assert_float(gap).is_equal_approx(PortWing.ALLEY * PortWing.METRE, 0.001)
			assert_float(wing.middles[wing.yard[0]] - wing.length_of(wing.yard[0]) / 2.0).is_greater_equal(
				PortWing.PORT_EDGE - 0.001
			)
			for piece: StringName in wing.yard:
				var place: Vector2 = wing.place_in(piece, 0.0)
				for other: StringName in wing.quay:
					assert_float(place.distance_to(wing.place_in(other, 0.0))).is_greater(6.0)


## Il prend la forme de la côte : ni au large, ni dans les terres.
func test_the_quay_follows_the_water() -> void:
	for port: Vector2 in _map.all_ports():
		for wing: PortWing in _map.port_plan(port).wings.values():
			for piece: StringName in wing.quay:
				var point: Vector2 = wing.place_in(piece, -1.5)
				var sea: Vector2 = _map.port_plan(port).shore.sea()
				var is_wet: bool = false
				var is_dry: bool = false
				for step: int in range(-8, 9):
					var height: float = _map.height_at(
						point + sea * (step / 8.0) * (FARTHEST_FROM_WATER + 3.0)
					)
					is_wet = is_wet or height < 0.0
					is_dry = is_dry or height >= 0.0
				assert_bool(is_wet and is_dry).override_failure_message(
					"port %s, quai %s" % [port, point]
				).is_true()


func test_the_two_wings_leave_the_port_on_opposite_sides() -> void:
	for port: Vector2 in _map.all_ports():
		var plan: PortPlan = _map.port_plan(port)
		assert_int(plan.wings[Building.WAREHOUSE].side).is_equal(
			-plan.wings[Building.SHIPYARD].side
		)


func test_the_shipyard_always_launches_into_open_water() -> void:
	for port: Vector2 in _map.all_ports():
		assert_float(
			PortPlan.launch_run(_map, _map.port_plan(port).wings[Building.SHIPYARD])
		).override_failure_message("port %s" % port).is_greater_equal(SHORTEST_LAUNCH)


## Côté, ordre des tronçons, quai ouvert et forme de la côte : deux ports ne se ressemblent pas.
func test_every_port_has_its_own_plan() -> void:
	var plans: Dictionary[String, Vector2] = {}
	for port: Vector2 in _map.all_ports():
		var plan: PortPlan = _map.port_plan(port)
		var words: PackedStringArray = []
		for wing: PortWing in plan.wings.values():
			words.append("%d %d %.1f %s %s" % [
				wing.side, wing.face, wing.stretch, wing.quay, wing.yard,
			])
		var key: String = " ".join(words)
		assert_bool(plans.has(key)).override_failure_message(
			"%s comme %s" % [port, plans.get(key)]
		).is_false()
		plans[key] = port


func test_every_player_sees_the_same_plan() -> void:
	var other: SeaMap = CaribbeanMap.create()
	for port: Vector2 in _map.start_ports:
		for building: int in PortExtension.ALL:
			assert_vector(PortExtension.place_of(other, port, building)).is_equal(
				PortExtension.place_of(_map, port, building)
			)


## On entre dans une aile par la terre, hors des murs.
func test_the_doors_of_a_wing_open_on_the_land_side() -> void:
	for port: Vector2 in _map.all_ports():
		for building: int in PortWing.PIECES:
			var place: Vector2 = PortExtension.place_of(_map, port, building)
			var walls: PackedVector3Array = Doorway.walls_of(_map, building, place, _balance)
			var doors: Array[Doorway] = Doorway.of_site(_map, building, place, 0, _balance)
			assert_float(doors[0].outward.dot(_map.port_plan(port).shore.sea())).is_less(-0.3)
			for door: Doorway in doors:
				for wall: Vector3 in walls:
					assert_float(door.place.distance_to(Vector2(wall.x, wall.y))).is_greater(wall.z)


## La place des ailes et de l'enceinte est gardée avant les travaux : les routes la contournent,
## et rien ne s'y bâtit.
func test_roads_go_around_the_reserve_of_the_port_before_and_after_the_works() -> void:
	for site: Vector2 in _map.start_ports:
		var reserve: PackedVector2Array = _map.port_plan(site).reserve()
		for is_built: bool in [false, true]:
			var state := Match.new(_balance, 1000, _map)
			state.add_player(1, Faction.FRENCH)
			var port: Port = state.add_port(1, site)
			port.opened = port.harvestable.filter(func(goods: int) -> bool: return goods != Goods.WOOD)
			if is_built:
				for building: int in PortExtension.ALL:
					port.add_building(building, PortExtension.place_of(_map, site, building))
			RoadSystem.new().tick(state, 0.1)
			assert_int(port.roads.size()).is_greater_equal(port.opened.size())
			for road: PackedVector2Array in port.roads:
				# Elle part de la porte du port ou d'une aile, puis en sort droit et n'y revient pas.
				var inside: Array[PackedVector2Array] = Geometry2D.intersect_polyline_with_polygon(
					road, reserve
				)
				var length: float = 0.0
				for part: PackedVector2Array in inside:
					length += RoadSystem.length_of(part)
				assert_float(length).override_failure_message(
					"port %s, bâti %s : %.1f dans la place gardée" % [site, is_built, length]
				).is_less(LONGEST_WAY_OUT)


## L'enceinte du Fort tient tout entière dans la place gardée, quelles que soient les ailes.
func test_the_reserve_holds_every_wall_of_the_wings_and_the_fort() -> void:
	for port: Vector2 in _map.all_ports():
		var plan: PortPlan = _map.port_plan(port)
		for building: int in PortExtension.ALL:
			for wall: Vector3 in Doorway.walls_of(
				_map, building, PortExtension.place_of(_map, port, building), _balance
			):
				var middle := Vector2(wall.x, wall.y)
				assert_float(PortOutline.distance_to(plan.reserve(), middle)).is_equal(0.0)
				assert_bool(plan.is_reserved(middle, 0.1)).is_true()


func test_nothing_grows_nor_is_built_where_a_wing_will_stand() -> void:
	for port: Vector2 in _map.all_ports():
		var plan: PortPlan = _map.port_plan(port)
		for wing: PortWing in plan.wings.values():
			for point: Vector2 in wing.spine():
				assert_array(Array(_map.forest().near(point, 3.0))).is_empty()
				assert_bool(plan.is_reserved(point, _balance.building_radius)).is_true()


## Le Fort est le port lui-même, entouré de murs : contre son rempart, entre les deux ailes, et
## sa porte vers les terres.
func test_the_fort_walls_in_the_port() -> void:
	for port: Vector2 in _map.all_ports():
		var plan: PortPlan = _map.port_plan(port)
		var place: Vector2 = PortExtension.place_of(_map, port, Building.FORT)
		assert_bool(_map.is_land(place)).override_failure_message("port %s" % port).is_true()
		assert_float(place.distance_to(port)).is_between(
			PortPlan.CITADEL_NEAREST - 0.01, PortPlan.CITADEL_FARTHEST + 0.01
		)
		assert_bool(plan.is_reserved(place, _balance.building_radius)).is_true()
		assert_array(Array(_map.forest().near(place, Balance.FORT_RADIUS))).is_empty()
		# Le même sol plat sous le milieu et sous chaque bastion, au-dessus de la mer.
		for point: Vector2 in plan.citadel_ground():
			assert_float(_map.height_at(point)).override_failure_message("port %s" % port).is_greater(0.0)
			assert_float(plan.level_at(_map, point)).is_equal(_map.height_at(place))
		var gate: Doorway = Doorway.of_site(_map, Building.FORT, place, 0, _balance)[0]
		assert_float(gate.outward.dot((place - port).normalized())).is_greater(0.99)
		for wing: PortWing in plan.wings.values():
			for wall: Vector3 in wing.walls():
				assert_float(place.distance_to(Vector2(wall.x, wall.y))).override_failure_message(
					"port %s, aile %d" % [port, wing.building]
				).is_greater(wall.z + Balance.FORT_RADIUS)
