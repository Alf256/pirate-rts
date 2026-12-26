extends GdUnitTestSuite
## Stades visibles d'un navire et d'un bâtiment en construction.

const PLAYER_ID: int = 1
const ENEMY_ID: int = 2
const PLACE: Vector2 = Vector2(12, 5)
## Avancement au milieu de chaque stade.
const PROGRESS: Array[float] = [0.1, 0.3, 0.6, 0.9]

var _state: Match
var _display: PortDisplay
var _port: Port


func before_test() -> void:
	_state = Match.new(Balance.new(), 1000)
	_state.add_player(PLAYER_ID, Faction.SPANISH)
	_state.add_player(ENEMY_ID, Faction.PIRATE)
	_port = _state.add_port(PLAYER_ID, Vector2.ZERO)
	_display = _new_display()


func test_the_stage_follows_the_progress() -> void:
	assert_int(ConstructionStage.of(0.0)).is_equal(1)
	assert_int(ConstructionStage.of(0.249)).is_equal(1)
	assert_int(ConstructionStage.of(0.25)).is_equal(2)
	assert_int(ConstructionStage.of(0.5)).is_equal(3)
	assert_int(ConstructionStage.of(0.75)).is_equal(4)
	assert_int(ConstructionStage.of(1.0)).is_equal(4)


func test_every_site_changes_at_each_of_its_four_stages() -> void:
	var scenes: Array[PackedScene] = []
	scenes.assign(ShipModels.SLIPS.values() + FactionModels.SAWMILL_SITES.values())
	for faction: int in FactionModels.PORTS:
		for building: int in Building.of_faction(faction):
			for copy: int in Balance.new().building_limit(building):
				scenes.append(FactionModels.building_site_scene(building, faction, copy))
	for scene: PackedScene in scenes:
		var model: Node3D = auto_free(FactionModels.create(scene))
		var seen: Array[Array] = []
		# Les cales reçoivent la coque puis les mâts du vrai navire, et n'ont que les
		# étais à changer ensuite.
		var count: int = 2 if scene in ShipModels.SLIPS.values() else ConstructionStage.COUNT
		for stage: int in range(1, count + 1):
			ConstructionStage.show_layers(model, stage)
			seen.append(_shown_layers(model))
			assert_array(seen[-1]).is_not_empty()
			assert_int(seen.count(seen[-1])).is_equal(1)


func test_a_building_rises_with_the_work_done() -> void:
	var unit: Settlers = _state.settlers.values()[0]
	unit.building = Building.WAREHOUSE
	unit.building_place = PLACE
	var seen: Array[Array] = []
	for progress: float in PROGRESS:
		unit.building_time_left = _state.balance.building_time * (1.0 - progress)
		_show(_display)
		seen.append(_shown_layers(_site(_display, unit)))
		assert_int(seen.count(seen[-1])).is_equal(1)
		# Un joueur revenu en cours de partie voit le même stade.
		var late: PortDisplay = _new_display()
		_show(late)
		assert_array(_shown_layers(_site(late, unit))).is_equal(seen[-1])


func test_a_ship_grows_on_its_slip_beside_the_port() -> void:
	_port.build_duration = 60.0
	var parts: Array[int] = []
	for progress: float in PROGRESS:
		_port.build_time_left = 60.0 * (1.0 - progress)
		_show(_display)
		var slip: ShipSlip = _node(_display).slip()
		assert_object(slip).is_not_null()
		assert_float(MapSpace.to_map(slip.global_position).length()).is_between(6.0, 20.0)
		parts.append(_visible_meshes(slip._ship) if slip._ship.visible else 0)
	assert_array(parts.slice(0, 2)).is_equal([0, 0])
	assert_int(parts[2]).is_equal(1)
	assert_int(parts[3]).is_greater(1)
	_port.build_time_left = 0.0
	_show(_display)
	assert_object(_node(_display).slip()).is_null()


func test_the_slip_leaves_room_for_the_buildings() -> void:
	_port.build_duration = 60.0
	_port.build_time_left = 60.0
	_show(_display)
	var usual: Vector2 = MapSpace.to_map(_node(_display).slip().global_position)
	_port.add_building(Building.TOWER, usual)
	var other: PortDisplay = _new_display()
	_show(other)
	assert_float(
		MapSpace.to_map(_node(other).slip().global_position).distance_to(usual)
	).is_greater_equal(ShipSlip.CLEARANCE)


func test_an_enemy_sees_neither_the_ship_nor_the_building() -> void:
	_port.build_duration = 60.0
	_port.build_time_left = 30.0
	var unit: Settlers = _state.settlers.values()[0]
	unit.building = Building.TOWER
	unit.building_place = PLACE
	_state.add_ship(ENEMY_ID, Vector2(20, 0))
	_display.show_view(PlayerView.capture(_state, ENEMY_ID))
	assert_object(_node(_display).slip()).is_null()
	assert_bool(_node(_display).has_worksite(unit.id)).is_false()


func _new_display() -> PortDisplay:
	var display: PortDisplay = auto_free(PortDisplay.new())
	add_child(display)
	display.setup(SeaMap.open_sea(), func(_point: Vector2) -> float: return 0.0)
	return display


func _show(display: PortDisplay) -> void:
	display.show_view(PlayerView.capture(_state, PLAYER_ID))


func _node(display: PortDisplay) -> PortNode:
	return display.node_for(_port.id)


func _site(display: PortDisplay, unit: Settlers) -> Node3D:
	return _node(display)._sites[unit.id]


func _shown_layers(model: Node3D) -> Array:
	return model.find_children("stage_*", "Node3D", true, false).filter(
		func(layer: Node3D) -> bool: return layer.visible
	).map(func(layer: Node3D) -> String: return layer.name)


func _visible_meshes(model: Node3D) -> int:
	return model.find_children("*", "MeshInstance3D", true, false).filter(
		func(part: MeshInstance3D) -> bool: return part.visible
	).size()
