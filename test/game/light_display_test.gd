extends GdUnitTestSuite
## Lueur des phares, menu du feu de port et brouillard.

var _state: Match
var _port: Port


func before_test() -> void:
	_state = Match.new(Balance.new(), 1000)
	_state.add_player(1, Faction.FRENCH)
	_state.add_player(2, Faction.PIRATE)
	_port = _state.add_port(1, Vector2.ZERO)
	_port.add_building(Building.LIGHTHOUSE, Vector2(0, 40))


func test_an_enemy_sees_the_glow_only_at_night_and_only_if_it_burns() -> void:
	var display: LightDisplay = auto_free(LightDisplay.new())
	add_child(display)
	display.show_view(PlayerView.capture(_state, 2))
	assert_int(display.get_child_count()).is_equal(0)
	_state.time = _midnight()
	display.show_view(PlayerView.capture(_state, 2))
	assert_int(display.get_child_count()).is_equal(1)
	_port.is_light_out = true
	display.show_view(PlayerView.capture(_state, 2))
	await await_idle_frame()
	assert_int(display.get_child_count()).is_equal(0)


func test_the_menu_offers_the_harbour_light_to_a_grown_port() -> void:
	var actions: PortActions = auto_free(
		(load("res://game/ports/port_actions.tscn") as PackedScene).instantiate()
	)
	add_child(actions)
	actions.show_view(PlayerView.capture(_state, 1))
	actions.show_selected(_port.id)
	assert_str(actions.button_for(PortActions.HARBOUR_LIGHT).tooltip_text).contains("niveau 3")
	_port.level = 3
	actions.show_view(PlayerView.capture(_state, 1))
	assert_str(actions.button_for(PortActions.HARBOUR_LIGHT).tooltip_text).contains(
		"aussi loin que le jour"
	).contains("Prix")


func test_a_captured_port_offers_no_second_lighthouse() -> void:
	_port.owner_id = 2
	var actions: PortActions = auto_free(
		(load("res://game/ports/port_actions.tscn") as PackedScene).instantiate()
	)
	add_child(actions)
	actions.show_view(PlayerView.capture(_state, 2))
	actions.show_selected(_port.id)
	assert_object(
		actions.button_for(BuildingSystem.ORDERS[Building.WRECKERS_LIGHT])
	).is_null()


func test_a_light_without_oil_loses_its_flames() -> void:
	var node: PortNode = _node_of(Faction.FRENCH)
	node.add_building(Building.LIGHTHOUSE, Vector2(20, 5), 0.0)
	var flames: Node3D = node.find_children("Flames", "", true, false)[0]
	assert_bool(flames.visible).is_true()
	node.show_light_out(true)
	assert_bool(flames.visible).is_false()


func test_a_lighthouse_has_no_other_lamp_than_its_fire() -> void:
	var node: PortNode = _node_of(Faction.FRENCH)
	var lamps: int = node.find_children("*", "NightLamp", true, false).size()
	node.add_building(Building.LIGHTHOUSE, Vector2(20, 5), 0.0)
	assert_int(node.find_children("*", "NightLamp", true, false).size()).is_equal(lamps)
	node.add_building(Building.TOWER, Vector2(-20, 5), 0.0)
	assert_int(node.find_children("*", "NightLamp", true, false).size()).is_equal(lamps + 1)


func test_the_beam_turns_while_the_lighthouse_burns() -> void:
	var node: PortNode = _node_of(Faction.FRENCH)
	node.add_building(Building.LIGHTHOUSE, Vector2(20, 5), 0.0)
	var beam: Node3D = node.find_children("Beam", "", true, false)[0]
	var yaw: float = beam.rotation.y
	await await_idle_frame()
	assert_float(beam.rotation.y).is_not_equal(yaw)
	node.show_light_out(true)
	assert_bool(beam.visible).is_false()


func test_the_wreckers_light_has_no_beam() -> void:
	var node: PortNode = _node_of(Faction.PIRATE)
	node.add_building(Building.WRECKERS_LIGHT, Vector2(20, 5), 0.0)
	assert_array(node.find_children("Beam", "", true, false)).is_empty()


func test_the_harbour_light_stands_at_the_end_of_the_quay() -> void:
	var node: PortNode = _node_of(Faction.SPANISH)
	node.show_harbour_light(false, false)
	assert_array(node.find_children("HarbourLight", "", true, false)).is_empty()
	node.show_harbour_light(true, false)
	node.show_harbour_light(true, true)
	var posts: Array[Node] = node.find_children("HarbourLight", "", true, false)
	assert_int(posts.size()).is_equal(1)
	assert_bool((posts[0].find_children("Flames", "", true, false)[0] as Node3D).visible).is_false()


func _node_of(faction: int) -> PortNode:
	var node: PortNode = auto_free(
		(load("res://game/ports/port_node.tscn") as PackedScene).instantiate()
	)
	add_child(node)
	node.set_faction(faction)
	node.face(Vector2.RIGHT, func(_point: Vector2) -> float: return 0.0)
	return node


func _midnight() -> float:
	var balance := Balance.new()
	return balance.day_duration + balance.twilight_duration + balance.night_duration / 2.0
