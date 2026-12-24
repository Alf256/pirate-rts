extends GdUnitTestSuite
## Les colons ouvrent un sentier dans la forêt et font place à leurs bâtiments.

const PORT: Vector2 = Vector2.ZERO
const DEPOSIT: Vector2 = Vector2(0, 45)

var _scene: MatchScene
var _simulation: Simulation


func before_test() -> void:
	var map := SeaMap.open_sea()
	map.islands = [PackedVector2Array([
		Vector2(-80, -80), Vector2(80, -80), Vector2(80, 80), Vector2(-80, 80),
	])]
	map.deposits.append(Deposit.create(Goods.WOOD, DEPOSIT))
	_simulation = Simulation.new(
		MatchConfig.create([Faction.FRENCH], [Vector2(-160, 0)], 1000, map, [PORT])
	)
	var host := MatchHost.new(_simulation)
	var client := LocalMatchClient.new(host, 1)
	_scene = (load("res://game/match_scene.tscn") as PackedScene).instantiate()
	_scene.setup(client, map)
	var root: Node = auto_free(Node.new())
	for node: Node in [client, _scene, host]:
		root.add_child(node)
	add_child(root)


func test_walking_settlers_open_a_trail_to_their_deposit() -> void:
	assert_int(_plants_along_the_way()).is_greater(3)
	_simulation.advance(Balance.new().harvest_time_at(1) / 2.0)
	await await_millis(200)
	assert_int(_plants_along_the_way()).is_equal(0)


func test_a_finished_building_stands_on_clear_ground() -> void:
	await await_millis(150)
	var port: Port = _simulation.view_for(1).own_ports()[0]
	_simulation._state.ports[port.id].buildings.append(Building.TOWER)
	await await_millis(150)
	var ports: PortDisplay = _scene.get_node("PortDisplay")
	var tower: Vector3 = ports.node_for(port.id).building_model(Building.TOWER).global_position
	assert_int(_plants_within(Vector2(tower.x, tower.z), PortDisplay.BUILDING_RADIUS)).is_equal(0)


func _plants_along_the_way() -> int:
	var count: int = 0
	for step: int in range(8, 38, 2):
		count += _plants_within(PORT.move_toward(DEPOSIT, step), 1.0)
	return count


func _plants_within(center: Vector2, radius: float) -> int:
	var count: int = 0
	var display: MapDisplay = _scene.get_node("MapDisplay")
	for forest: Vegetation in display._forests:
		for places: PackedVector2Array in forest._places.values():
			for place: Vector2 in places:
				count += int(place.distance_to(center) < radius)
	return count
