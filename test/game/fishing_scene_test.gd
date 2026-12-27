extends GdUnitTestSuite
## La barque de pêche à l'écran : le banc à suivre, le filet, ses boutons et ceux de sa cabane.

const HUT: Vector2 = Vector2(0, 30)

var _simulation: Simulation
var _state: Match
var _host: MatchHost
var _scene: MatchScene
var _shoal: FishShoal


func before_test() -> void:
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(0, -160), Vector2(900, -160)], 1000,
		SeaMap.open_sea(), [Vector2.ZERO, Vector2(900, 0)]
	), TestBalance.endless_day())
	_state = _simulation._state
	_port().add_building(Building.FISHING_HUT, HUT)
	_port().building_levels[0] = 3
	_port().add_building(Building.SAWMILL, Vector2(-30, 0))
	_simulation.advance(1.0)
	_boat().position = Vector2(60, 60)
	_shoal = FishingSystem.add_shoal(_state, Vector2(72, 60))
	_shoal.phase_left = 9999.0
	_host = MatchHost.new(_simulation)
	var client := LocalMatchClient.new(_host, 1)
	_scene = (load("res://game/match_scene.tscn") as PackedScene).instantiate()
	_scene.setup(client, SeaMap.open_sea())
	var root: Node = auto_free(Node.new())
	for node: Node in [client, _scene, _host]:
		root.add_child(node)
	add_child(root)
	await await_millis(100)
	# Le temps n'avance que quand le test le demande.
	_host.set_physics_process(false)
	(_scene.get_node("Interface/Selection") as Selection)._select([_port().boat_id])


func test_a_right_click_on_a_shoal_sends_the_boat_there() -> void:
	var orders: OrderInput = _scene.get_node("OrderInput")
	assert_int(orders._shoal_at(_shoal.position + Vector2(6, 0))).is_equal(_shoal.id)
	assert_int(orders._shoal_at(_shoal.position + Vector2(60, 0))).is_equal(0)


func test_two_rings_show_the_right_distance_until_the_net_flies() -> void:
	var fishing: FishingDisplay = _scene.get_node("FishingDisplay")
	assert_bool(fishing.node_for(_shoal.id).visible).is_true()
	assert_dict(fishing._rings).is_empty()
	_follow()
	assert_array(fishing._rings.keys()).contains_exactly([_shoal.id])
	assert_object(fishing.net_of(_boat().id)).is_null()
	_key_h()
	await _advance(0.5)
	assert_float(_boat().net_progress).is_greater(0.0)
	assert_object(fishing.net_of(_boat().id)).is_not_null()
	assert_dict(fishing._rings).is_empty()
	_shoal.is_under = true
	await _advance(0.1)
	assert_bool(fishing.node_for(_shoal.id).visible).is_false()


func test_its_bar_offers_the_net_and_nothing_for_a_warship() -> void:
	var panel: ShipPanel = _scene.find_child("ShipPanel", true, false)
	var net: ActionButton = panel._whaleboats
	assert_bool(net.is_visible_in_tree()).is_true()
	assert_bool(net._action.refusal.is_empty()).is_false()
	_follow()
	await _advance(0.1)
	assert_str(net._action.refusal).is_empty()
	assert_str(net._action.note).contains("%")
	assert_bool(panel._module_choice.visible).is_false()
	assert_bool((_scene.find_child("FireControls", true, false) as FireControls).visible).is_false()


func test_the_hut_rebuilds_a_lost_boat() -> void:
	var view: PlayerView = _simulation.view_for(1)
	assert_str(ExploitationActions.describe_boat(view, view.ports[_port().id])).contains("en mer")
	_state.ships.erase(_port().boat_id)
	_port().stockpile = {Goods.WOOD: 1}
	view = _simulation.view_for(1)
	assert_str(ExploitationActions.describe_boat(view, view.ports[_port().id])).contains("perdue")
	var action: BarAction = ExploitationActions.rebuild_boat(view, view.ports[_port().id])
	assert_str(action.refusal).is_empty()
	assert_str(_simulation.submit(1, action.order)).is_empty()
	assert_object(_boat()).is_not_null()


func test_a_shoal_never_leaps_over_land() -> void:
	var map: SeaMap = CaribbeanMap.create()
	var fish: Shoal = auto_free(Shoal.new())
	add_child(fish)
	fish.scale = Vector3.ONE * ModelScale.FISH
	fish.swim(0.0)
	for point: Vector2 in FishShoal.places_of(Balance.new(), map):
		fish.position = MapSpace.to_scene(point)
		for step: int in 60:
			for index: int in Shoal.SIZE:
				var place: Vector3 = fish.transform * fish.pose(index, step * 0.2).origin
				assert_bool(map.is_land(Vector2(place.x, place.z))).is_false()


func _follow() -> void:
	assert_str(_simulation.submit(
		1, FishingSystem.fish_order([_boat().id], _shoal.id)
	)).is_empty()
	_scene._on_view_received(_simulation.view_for(1))


func _advance(seconds: float) -> void:
	_simulation.advance(seconds)
	_scene._on_view_received(_simulation.view_for(1))
	await await_millis(20)


func _key_h() -> void:
	var event := InputEventKey.new()
	event.keycode = KEY_H
	event.physical_keycode = KEY_H
	event.pressed = true
	(_scene.get_node("AttackInput") as AttackInput)._unhandled_key_input(event)


func _boat() -> Ship:
	return _state.ships.get(_port().boat_id)


func _port() -> Port:
	return _state.ports.values()[0]
