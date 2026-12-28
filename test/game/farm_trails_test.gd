extends GdUnitTestSuite
## Les chemins de terre d'un domaine : un par extension, sans marcher sur les cultures ni à travers
## les murs.

const SAWMILL_PLACE: Vector2 = Vector2(20, 5)
## Un chemin arrondi peut mordre un peu sur ce qu'il contourne.
const BRUSH: float = 0.35

var _state: Match
var _port: Port


func test_every_extension_of_a_field_or_a_quarry_has_its_trail() -> void:
	var map: SeaMap = CaribbeanMap.create()
	# Un port sur trois suffit : lire la place des cours est long.
	for index: int in range(0, map.all_ports().size(), 3):
		var start: Vector2 = map.all_ports()[index]
		for goods: int in [Goods.FOOD, Goods.STONE]:
			_new_match(map, start)
			var deposit: Deposit = map.deposit_for(start, _state.balance.harvest_range, goods)
			if deposit == null:
				continue
			_port.opened.append(goods)
			_port.opened_levels[goods] = 1
			_port.reserve_levels[goods] = 1
			if goods == Goods.FOOD:
				_port.mill_level = 1
				_port.bakery_level = 1
			for turn: int in 2:
				var faction: int = [Faction.FRENCH, Faction.PIRATE][turn]
				_port.opened_turns[goods] = turn
				var domain: FarmDomain = _domain(map, deposit)
				var yard: FarmYard = map.farm_yard(deposit)
				var trails: FarmTrails = auto_free(FarmTrails.new())
				var home: FarmTrails.Home = FarmTrails.home_in(yard, turn, faction)
				trails.show_trails(domain, home, _flat)
				_check(trails, domain, home)


func test_the_paving_of_a_road_covers_a_trail() -> void:
	var line: Array[PackedVector2Array] = [PackedVector2Array([Vector2.ZERO, Vector2(6, 0)])]
	var trail: MeshInstance3D = auto_free(
		RoadMesh.build(TrailNetwork.new(line, FarmTrails.HALF_WIDTH), _flat)
	)
	for faction: int in RoadMesh.PAVINGS:
		var road: MeshInstance3D = auto_free(RoadMesh.build(RoadNetwork.new(line, faction), _flat))
		assert_int(road.material_override.render_priority).is_greater(
			trail.material_override.render_priority
		)


func test_a_trail_appears_when_the_works_begin_and_leaves_with_them() -> void:
	var map: SeaMap = CaribbeanMap.create()
	_new_match(map, map.start_ports[0])
	_port.opened.append(Goods.FOOD)
	var field: Deposit = map.deposit_for(_port.position, _state.balance.harvest_range, Goods.FOOD)
	var display: DepositDisplay = auto_free(DepositDisplay.new())
	add_child(display)
	display.show_deposits(map, map.height_at)
	display.show_view(PlayerView.capture(_state, 1))
	assert_array(display.node_for(field).trails().trails()).is_empty()
	var site: Worksite = TestMaps.start_works(
		_state, _port, Worksite.Kind.EXTENSION, map.mill_place(field)
	)
	site.extension = FarmExtension.MILL
	site.goods = Goods.FOOD
	display.show_view(PlayerView.capture(_state, 1))
	assert_array(display.node_for(field).trails().trails()).is_not_empty()
	_state.worksites.erase(site.id)
	display.show_view(PlayerView.capture(_state, 1))
	assert_array(display.node_for(field).trails().trails()).is_empty()


func test_a_sawmill_and_a_fishing_hut_have_their_trails() -> void:
	for building: int in [Building.SAWMILL, Building.FISHING_HUT]:
		var map: SeaMap = SeaMap.open_sea()
		_new_match(map, Vector2.ZERO)
		_port.add_building(building, SAWMILL_PLACE)
		_port.building_reserves[0] = 1
		if building == Building.SAWMILL:
			_port.building_saws[0] = 1
			_port.building_nurseries[0] = 1
		var domain: FarmDomain = FarmDomain.of_building(
			_state.balance, map, _port, _state.worksites_of(_port), 0
		)
		var trails: FarmTrails = auto_free(FarmTrails.new())
		var home: FarmTrails.Home = FarmTrails.home_of(domain, 0.0, Faction.FRENCH)
		trails.show_trails(domain, home, _flat)
		_check(trails, domain, home)


## Celle que le joueur place a déjà le sien.
func test_the_extension_being_placed_is_linked_too() -> void:
	var map: SeaMap = CaribbeanMap.create()
	_new_match(map, map.start_ports[0])
	_port.opened.append(Goods.FOOD)
	var field: Deposit = map.deposit_for(_port.position, _state.balance.harvest_range, Goods.FOOD)
	var yard: FarmYard = map.farm_yard(field)
	var trails: FarmTrails = auto_free(FarmTrails.new())
	trails.show_trails(_domain(map, field), FarmTrails.home_in(yard, 0, Faction.FRENCH), _flat,
		ExtensionSpot.create(FarmExtension.MILL, field.position, yard.mill_place()))
	assert_float(trails.trails()[0][-1].distance_to(yard.mill_place())).is_less(
		FarmDomain.RADII[FarmExtension.MILL]
	)


func _check(trails: FarmTrails, domain: FarmDomain, home: FarmTrails.Home) -> void:
	for spot: ExtensionSpot in domain.spots:
		var ends: Array[PackedVector2Array] = trails.trails().filter(
			func(trail: PackedVector2Array) -> bool:
				return trail[-1].distance_to(spot.place) < spot.radius()
		)
		assert_int(ends.size()).override_failure_message(
			"Pas de chemin vers « %s »" % FarmExtension.NAMES[spot.extension]
		).is_equal(1)
		var front: Vector2 = FarmTrails.front_of(spot, home)
		if not ends.is_empty() and front != Vector2.ZERO:
			# Il arrive tout droit devant la porte.
			var last: PackedVector2Array = ends[0].slice(-2)
			assert_float((last[0] - last[1]).normalized().dot(front)).is_greater(0.95)
	for trail: PackedVector2Array in trails.trails():
		for point: Vector2 in RoadNetwork.spread(trail, 0.3):
			for spot: ExtensionSpot in domain.spots:
				if trail[-1].distance_to(spot.place) >= spot.radius():
					assert_float(point.distance_to(spot.place)).is_greater(
						spot.radius() * FarmTrails.WALL - BRUSH
					)
	var seam: PackedVector2Array = domain.field_seam()
	if not seam.is_empty():
		# Un chemin passe entre les deux champs, jusqu'au bout.
		assert_bool(trails.trails().any(func(trail: PackedVector2Array) -> bool:
			return trail[-1].distance_to(seam[1]) < 1.0
		)).is_true()


func _domain(map: SeaMap, deposit: Deposit) -> FarmDomain:
	return FarmDomain.of_farm(
		_state.balance, map, _port, _state.worksites_of(_port), deposit
	)


func _new_match(map: SeaMap, start: Vector2) -> void:
	_state = Match.new(Balance.new(), 1000, map)
	_state.add_player(1, Faction.FRENCH)
	_port = _state.add_port(1, start)


static func _flat(_point: Vector2) -> float:
	return 1.0
