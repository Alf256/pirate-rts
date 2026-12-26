extends GdUnitTestSuite
## Places où l'entrepôt, le chantier naval et le Fort s'accolent au port, sur la vraie carte.

var _map: SeaMap = CaribbeanMap.create()
var _balance := Balance.new()


func test_every_port_of_the_map_has_a_sound_place_for_each_side() -> void:
	for port: Vector2 in _map.all_ports():
		var places: PackedVector2Array = _map.extension_places(port)
		assert_int(places.size()).is_equal(PortExtension.Side.size())
		for side: int in places.size():
			var kind: int = Building.SHIPYARD if side == PortExtension.Side.SHORE else Building.WAREHOUSE
			assert_str(BuildingGround.refusal_of_ground(_balance, _map, kind, places[side])).override_failure_message(
				"port %s, côté %d : %s" % [port, side, places[side]]
			).is_empty()
			assert_float(places[side].distance_to(port)).is_between(PortExtension.NEAREST - 0.01, PortExtension.FARTHEST)
			for other: int in side:
				assert_float(places[side].distance_to(places[other])).is_greater(_balance.building_radius * 2.0)


func test_the_shipyard_always_launches_into_open_water() -> void:
	for port: Vector2 in _map.all_ports():
		var place: Vector2 = PortExtension.place_of(_map, port, Building.SHIPYARD)
		assert_bool(PortExtension.has_launch_run(_map, place, _balance.building_radius)).override_failure_message(
			"port %s, chantier %s" % [port, place]
		).is_true()


func test_no_farmhouse_takes_the_place_of_the_fort() -> void:
	for port: Vector2 in _map.all_ports():
		var felled: Dictionary[int, bool] = {}
		for tree: int in _map.forest().near(port, 60.0):
			felled[tree] = true
		assert_str(BuildingGround.rejection_for(
			_balance, _map, felled, port, [], Building.FORT,
			PortExtension.place_of(_map, port, Building.FORT)
		)).override_failure_message("port %s" % port).is_empty()
