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
	assert_int(roads.road_count(_port.id)).is_equal(0)
	_port.add_building(Building.DISTILLERY, PLACE)
	_port.stockpile = {Goods.FOOD: 2}
	_simulation.advance(3.0)
	_show()
	assert_int(roads.road_count(_port.id)).is_equal(1)
	var porters: Porters = _state.porters.values()[0]
	var node: SettlersNode = roads.porters_node(porters.id)
	assert_int(node.standing_count()).is_equal(Porters.COUNT)
	assert_int(node.carried()).is_equal(Goods.FOOD)
	assert_bool(node.is_outside()).is_true()
	_simulation.advance(RoadSystem.length_of(_port.roads[0]) / _state.balance.porters_speed)
	_show()
	assert_int(node.carried()).is_equal(Goods.NONE)
	assert_bool(node.is_outside()).is_true()
	_port.remove_building(0)
	_simulation.advance(0.1)
	_show()
	assert_int(roads.road_count(_port.id)).is_equal(0)
	assert_object(roads.porters_node(porters.id)).is_null()


func test_the_ribbon_follows_the_road_on_the_ground() -> void:
	var road: PackedVector2Array = [Vector2.ZERO, Vector2(10, 0), Vector2(10, 8)]
	var ribbon: MeshInstance3D = auto_free(
		RoadMesh.build(road, func(point: Vector2) -> float: return point.x)
	)
	var box: AABB = ribbon.get_aabb()
	assert_float(box.end.y).is_between(10.0, 10.0 + RoadMesh.HALF_WIDTH)
	assert_float(box.size.z).is_between(8.0, 8.0 + RoadMesh.HALF_WIDTH * 2.0)


func test_the_menus_say_that_the_porters_are_on_their_way() -> void:
	_port.add_building(Building.DISTILLERY, PLACE)
	_port.add_building(Building.SHIPYARD, -PLACE)
	_port.add_building(Building.MUSKETEERS_HALL, PLACE.orthogonal())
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
	assert_str((row.get_node("Content/Status") as Label).text).is_equal("porteurs en route")
	assert_str((menu.get_node("%PortActions/%Status") as Label).text).contains("porteurs")
	menu.select(0)
	var barracks: BarracksMenu = _scene.find_children("*", "BarracksMenu", true, false)[0]
	barracks.select(_port.id)
	var recruit: ActionButton = barracks.button_for(SoldiersSystem.RECRUIT)
	assert_bool(recruit.disabled).is_true()
	assert_str(recruit.tooltip_text).contains("porteurs")
	_state.porters_for(_port, Building.DISTILLERY).flee(9.0)
	_show()
	menu.select(_port.id)
	assert_str((row.get_node("Content/Status") as Label).text).is_equal("porteurs en fuite")


func _show() -> void:
	_client.view_received.emit(
		PlayerView.from_dict(PlayerView.capture(_state, 1).to_dict())
	)
