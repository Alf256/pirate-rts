extends GdUnitTestSuite
## Les colons ouvrent un sentier dans la forêt et défrichent autour de leur port.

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


## Du bouton jusqu'à la clairière agrandie.
func test_settlers_clear_land_from_the_bar_and_the_trees_fall() -> void:
	await await_millis(150)
	var port: Port = _simulation.view_for(1).own_ports()[0]
	var before: int = _plants_within(PORT, Vegetation.CLEARING + PortDisplay.PLOT_WIDTH)
	assert_int(before).is_greater(0)
	(_scene.get_node("Interface/ControlBar/%PortPanel") as PortPanel).select(port.id)
	var actions: PortActions = _scene.get_node("Interface/ControlBar/%PortActions")
	var button: ActionButton = actions.button_for(ClearingSystem.CLEAR)
	var tower: ActionButton = actions.button_for(BuildingSystem.ORDERS[Building.TOWER])
	assert_str(tower.tooltip_text).contains("défricher")
	button.pressed.emit()
	await await_millis(200)
	var unit: Settlers = _simulation.view_for(1).settlers_of(port.id)[0]
	assert_bool(unit.is_clearing()).is_true()
	_simulation.advance(unit.time_left + unit.clearing_time_left + 1.0)
	await await_millis(200)
	assert_int(_plants_within(PORT, Vegetation.CLEARING + PortDisplay.PLOT_WIDTH)).is_equal(0)
	assert_int(_plants_within(PORT, 15.0)).is_greater(0)
	assert_str(tower.tooltip_text).not_contains("défricher")
	var level: Label = _scene.get_node("Interface/ControlBar/%PortPanel").get_node("%Level")
	assert_str(level.text).contains("Terrains libres : 1")
	var shown: PortNode = (_scene.get_node("PortDisplay") as PortDisplay).node_for(port.id)
	var stumps: Array = shown._stumps.filter(func(stump: Node3D) -> bool: return stump.visible)
	assert_array(stumps).has_size(1)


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
