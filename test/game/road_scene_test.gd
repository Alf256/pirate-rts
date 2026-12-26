extends GdUnitTestSuite
## Routes et porteurs à l'écran, et ce qu'en disent les menus.

const PLACE: Vector2 = Vector2(24, 0)

var _simulation: Simulation
var _state: Match
var _port: Port
var _scene: MatchScene
var _client: MatchClient


func before_test() -> void:
	var balance := Balance.new()
	balance.storm_count = 0
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(0, -300), Vector2(900, -300)],
		1000, SeaMap.open_sea(), [Vector2.ZERO, Vector2(900, 0)]
	), balance)
	_state = _simulation._state
	_port = _state.ports_of(1)[0]
	_client = auto_free(MatchClient.new())
	_scene = preload("res://game/match_scene.tscn").instantiate()
	_scene.setup(_client, SeaMap.open_sea())
	add_child(auto_free(_scene))


func test_the_road_and_its_porters_appear_then_go_with_the_building() -> void:
	var roads: RoadDisplay = _scene.get_node("RoadDisplay")
	_show()
	assert_object(roads.surface_of(_port.id)).is_null()
	_port.add_building(Building.DISTILLERY, PLACE)
	_port.stockpile = {Goods.FOOD: 2}
	_simulation.advance(3.0)
	_show()
	assert_object(roads.surface_of(_port.id)).is_not_null()
	var porters: Porters = _state.porters.values()[0]
	var node: CartNode = roads.cart_node(porters.id)
	assert_int(node.carried()).is_equal(Goods.FOOD)
	assert_bool(node.visible).is_true()
	_simulation.advance(RoadSystem.length_of(_port.roads[0]) / _state.balance.cart_speed)
	_show()
	assert_int(node.carried()).is_equal(Goods.NONE)
	assert_bool(node.visible).is_true()
	_port.remove_building(0)
	_simulation.advance(0.1)
	_show()
	assert_object(roads.surface_of(_port.id)).is_null()
	assert_object(roads.cart_node(porters.id)).is_null()


func test_the_surface_follows_the_road_on_the_ground() -> void:
	var road: PackedVector2Array = [Vector2.ZERO, Vector2(10, 0), Vector2(10, 8)]
	var surface: MeshInstance3D = auto_free(RoadMesh.build(
		RoadNetwork.new([road]), func(point: Vector2) -> float: return point.x
	))
	var box: AABB = surface.get_aabb()
	assert_float(box.end.y).is_between(10.0, 10.0 + RoadNetwork.SQUARE * 2.0)
	assert_float(box.size.z).is_between(8.0, 8.0 + RoadNetwork.SQUARE * 3.0)


## Une charrette roule sur la chaussée dessinée, plus haute que la terre autour.
func test_carts_know_the_height_of_the_surface() -> void:
	var road: PackedVector2Array = [Vector2.ZERO, Vector2(20, 0)]
	var ground: Callable = func(point: Vector2) -> float: return 1.0 + point.x * 0.2
	var network := RoadNetwork.new([road])
	var surface: MeshInstance3D = auto_free(RoadMesh.build(network, ground))
	for point: Vector3 in surface.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var place: Vector2 = MapSpace.to_map(point) + Vector2.ONE * 0.0001
		if network.edge_at(place) < 0.0:
			assert_float(RoadMesh.height_at(network, ground, place)).is_equal_approx(point.y, 0.001)
			assert_float(point.y).is_greater(ground.call(place) as float)
	assert_float(RoadMesh.height_at(network, ground, Vector2(10, 4))).is_equal(-INF)


## Chez les pirates, une roue se pose sur les planches et ne passe jamais au travers.
func test_no_plank_rises_above_the_wheels() -> void:
	var ground: Callable = func(point: Vector2) -> float: return 1.0 + point.x * 0.2
	var network := RoadNetwork.new([PackedVector2Array([Vector2.ZERO, Vector2(20, 6)])], Faction.PIRATE)
	var side: Roadside = auto_free(Roadside.new())
	side.dress(network, ground, [], Faction.PIRATE)
	var planks: MultiMesh = (side.get_node("plank") as MultiMeshInstance3D).multimesh
	var top: float = planks.mesh.get_aabb().end.y
	assert_int(side.places_of[&"plank"].size()).is_greater(10)
	for place: Transform3D in side.places_of[&"plank"]:
		for across: float in [-0.4, 0.0, 0.4]:
			var point: Vector3 = place * Vector3(0.0, top, across)
			var tread: float = RoadMesh.tread_at(network, ground, MapSpace.to_map(point))
			assert_float(tread - point.y).is_between(-0.004, 0.02)


func test_two_roads_that_share_their_start_meet_without_a_seam() -> void:
	var trunk: PackedVector2Array = [Vector2.ZERO, Vector2(20, 0)]
	var branch: PackedVector2Array = [Vector2.ZERO, Vector2(8, 0), Vector2(11, 1), Vector2(16, 9)]
	var network := RoadNetwork.new([trunk, branch])
	assert_int(network.branches.size()).is_equal(2)
	assert_vector(network.branches[1][0]).is_equal(Vector2(8, 0))
	# Tout le croisement est pavé, et le reste garde la largeur d'une seule route.
	for point: Vector2 in [Vector2(8, 0), Vector2(10, 0.5), Vector2(11, 0.5)]:
		assert_float(network.edge_at(point)).is_less(-0.2)
	assert_float(network.edge_at(Vector2(4, RoadNetwork.HALF_WIDTH + 0.1))).is_greater(0.0)


func test_each_faction_has_its_own_paving_and_lanterns() -> void:
	var road: PackedVector2Array = [Vector2.ZERO, Vector2(30, 0)]
	var network := RoadNetwork.new([road])
	var flat: Callable = func(_point: Vector2) -> float: return 1.0
	var pavings: Array = []
	for faction: int in [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]:
		var surface: MeshInstance3D = auto_free(RoadMesh.build(RoadNetwork.new([road], faction), flat))
		pavings.append((surface.material_override as ShaderMaterial).get_shader_parameter(&"paving"))
		var side: Roadside = auto_free(Roadside.new())
		side.dress(network, flat, [Vector3(30, 0, 2.5)], faction)
		assert_int(side.lamp_count()).is_greater(1)
		for piece: Node in side.get_children():
			if piece is MeshInstance3D:
				var place: Vector2 = MapSpace.to_map((piece as Node3D).position)
				assert_float(network.edge_at(place)).is_greater(0.0)
	assert_array(pavings).contains_exactly([0, 1, 2])


## Aux deux bouts d'une route, la chaussée touche l'entrée et rien n'en barre le passage.
func test_nothing_stands_before_an_entrance() -> void:
	var road: PackedVector2Array = [Vector2.ZERO, Vector2(12, 0), Vector2(20, 6), Vector2(20, 14)]
	var network := RoadNetwork.new([road])
	var flat: Callable = func(_point: Vector2) -> float: return 1.0
	assert_float(network.edge_at(road[-1] + Vector2(0, 1.3))).is_less(0.0)
	for faction: int in [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]:
		var side: Roadside = auto_free(Roadside.new())
		side.dress(network, flat, [], faction)
		var pieces: PackedVector2Array = _pieces_of(side)
		assert_int(pieces.size()).is_greater(20)
		for piece: Vector2 in pieces:
			# Un demi-pas de marge : une bordure a une épaisseur.
			assert_bool(piece.y > 14.1 and absf(piece.x - 20.0) < 1.5).is_false()
			assert_bool(piece.x < -0.1 and absf(piece.y) < 1.5).is_false()


func _pieces_of(side: Roadside) -> PackedVector2Array:
	var places: PackedVector2Array = []
	for pieces: Array in side.places_of.values():
		for place: Transform3D in pieces:
			places.append(MapSpace.to_map(place.origin))
	for lamp: MeshInstance3D in side.find_children("lamp_*", "MeshInstance3D", false, false):
		places.append(MapSpace.to_map(lamp.position))
	return places


func test_the_menus_say_that_the_cart_is_on_its_way() -> void:
	_port.add_building(Building.DISTILLERY, PLACE)
	_port.add_building(Building.SHIPYARD, -PLACE)
	_port.add_building(Building.FORT, PLACE.orthogonal())
	for goods: int in Goods.ALL:
		_port.stockpile[goods] = 9
	_port.stockpile[Goods.RUM] = 0
	_state.players[1].max_ships = 5
	_simulation.advance(0.2)
	assert_str(_simulation.submit(1, ConstructionSystem.build_order(_port.id))).is_empty()
	assert_str(_simulation.submit(1, SoldiersSystem.recruit_order(_port.id))).is_empty()
	_simulation.advance(1.0)
	_show()
	var bar: Node = _scene.get_node("Interface/ControlBar")
	var menu: PortMenu = bar.get_node("%PortMenu")
	menu.select(_port.id)
	var row: RefiningRow = menu.get_node("%RefiningPanel").get_child(0)
	assert_str((row.get_node("Content/Status") as Label).text).is_equal("charrette en route")
	assert_str((menu.get_node("%PortActions/%Status") as Label).text).contains("charrette")
	menu.select(0)
	var barracks: BarracksMenu = _scene.find_children("*", "BarracksMenu", true, false)[0]
	barracks.select(_port.id)
	var recruit: ActionButton = barracks.button_for(SoldiersSystem.RECRUIT)
	assert_bool(recruit.disabled).is_true()
	assert_str(recruit.tooltip_text).contains("charrette")
	_state.porters_for(_port, Building.DISTILLERY).flee(9.0)
	_show()
	menu.select(_port.id)
	assert_str((row.get_node("Content/Status") as Label).text).is_equal("charrette en fuite")


func _show() -> void:
	_client.view_received.emit(
		PlayerView.from_dict(PlayerView.capture(_state, 1).to_dict())
	)
