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
				_port.opened_turns[goods] = turn
				var domain: FarmDomain = _domain(map, deposit)
				var yard: FarmYard = map.farm_yard(deposit)
				var trails: FarmTrails = auto_free(FarmTrails.new())
				trails.show_trails(domain, FarmTrails.door_of(yard, turn), yard.place, _flat)
				_check(trails, domain)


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
		trails.show_trails(domain, domain.entrance(), domain.home, _flat)
		_check(trails, domain)


## Celle que le joueur place a déjà le sien.
func test_the_extension_being_placed_is_linked_too() -> void:
	var map: SeaMap = CaribbeanMap.create()
	_new_match(map, map.start_ports[0])
	_port.opened.append(Goods.FOOD)
	var field: Deposit = map.deposit_for(_port.position, _state.balance.harvest_range, Goods.FOOD)
	var yard: FarmYard = map.farm_yard(field)
	var trails: FarmTrails = auto_free(FarmTrails.new())
	trails.show_trails(_domain(map, field), FarmTrails.door_of(yard, 0), yard.place, _flat,
		ExtensionSpot.create(FarmExtension.MILL, field.position, yard.mill_place()))
	assert_float(trails.trails()[0][-1].distance_to(yard.mill_place())).is_less(
		FarmDomain.RADII[FarmExtension.MILL]
	)


func _check(trails: FarmTrails, domain: FarmDomain) -> void:
	for spot: ExtensionSpot in domain.spots:
		assert_bool(trails.trails().any(func(trail: PackedVector2Array) -> bool:
			return trail[-1].distance_to(spot.place) < spot.radius()
		)).override_failure_message(
			"Pas de chemin vers « %s »" % FarmExtension.NAMES[spot.extension]
		).is_true()
	for trail: PackedVector2Array in trails.trails():
		for point: Vector2 in RoadNetwork.spread(trail, 0.3):
			for spot: ExtensionSpot in domain.spots:
				if trail[-1].distance_to(spot.place) >= spot.radius():
					assert_float(point.distance_to(spot.place)).is_greater(
						spot.radius() * FarmTrails.WALL - BRUSH
					)
		if trail.size() == 2:
			# Celui-là s'arrête au bord des cultures.
			continue
		for field: PackedVector2Array in domain.worked_grounds():
			for point: Vector2 in trail.slice(trail.size() / 4):
				assert_float(FarmDomain.distance_to(field, point)).is_greater(0.0)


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
