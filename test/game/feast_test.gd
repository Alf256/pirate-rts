extends GdUnitTestSuite
## La fête d'un village à l'écran : le feu, la ronde, les tambours et le bouton du menu.


func test_the_village_dances_as_long_as_the_feast_lasts() -> void:
	var node: PortNode = auto_free(
		(load("res://game/ports/port_node.tscn") as PackedScene).instantiate()
	)
	add_child(node)
	node.set_faction(Faction.ISLANDER)
	node.show_feast(false)
	assert_object(node._feast).is_null()
	node.show_feast(true)
	var feast: Feast = node._feast
	node.show_feast(true)
	assert_object(node._feast).is_same(feast)
	var player: AnimationPlayer = feast.find_child("AnimationPlayer", true, false)
	assert_bool(player.is_playing()).is_true()
	var dancer: Node3D = feast.find_child("dancer_0", true, false)
	var before: Vector3 = dancer.global_position
	player.advance(1.0)
	assert_float(dancer.global_position.distance_to(before)).is_greater(0.1)
	node.show_feast(false)
	assert_object(node._feast).is_null()


func test_it_stands_on_dry_ground_beside_the_huts() -> void:
	var map: SeaMap = CaribbeanMap.create()
	for place: Vector2 in map.start_ports:
		var village := Port.new()
		village.position = place
		var feast: Vector2 = Feast.place_near(map, village, map.height_at)
		assert_bool(feast.is_finite()).override_failure_message(str(place)).is_true()
		assert_float(feast.distance_to(place)).is_equal_approx(Feast.DISTANCE, 0.01)
		assert_float(map.height_at(feast)).is_greater_equal(Feast.DRY)
	# En pleine mer, il reste le ponton.
	assert_bool(Feast.place_near(
		SeaMap.open_sea(), Port.new(), func(_point: Vector2) -> float: return 0.0
	).is_finite()).is_false()


func test_drums_fade_with_distance_and_zoom() -> void:
	var near: float = Feast.loudness(0.0, 30.0)
	assert_float(near).is_equal_approx(Feast.LOUDNESS, 0.001)
	assert_float(Feast.loudness(0.6, 30.0)).is_between(0.01, near - 0.01)
	assert_float(Feast.loudness(0.0, 200.0)).is_between(0.01, near / 2.0)
	assert_float(Feast.loudness(1.2, 30.0)).is_equal(0.0)


func test_the_village_menu_offers_a_feast_then_counts_it_down() -> void:
	var state := Match.new(Balance.new(), 1000)
	state.add_player(1, Faction.ISLANDER)
	state.add_player(2, Faction.PIRATE)
	var village: Port = state.add_port(1, Vector2.ZERO)
	var other: Port = state.add_port(2, Vector2(300, 0))
	village.happiness.points = 10
	village.stockpile = {Goods.FOOD: 1}
	var menu: PortActions = _menu()
	menu.show_view(PlayerView.capture(state, 1))
	menu.show_selected(village.id)
	var button: ActionButton = menu.button_for(FeastSystem.HOLD)
	assert_bool(button.disabled).is_false()
	assert_str(button.tooltip_text).contains("0:30").contains("50 points").contains("10 bonheur")
	village.feast_time_left = 12.0
	menu.show_view(PlayerView.capture(state, 1))
	button = menu.button_for(FeastSystem.HOLD)
	assert_bool(button.disabled).is_true()
	assert_str((menu.get_node("%Status") as Label).text).contains("0:12")
	var pirate: PortActions = _menu()
	pirate.show_view(PlayerView.capture(state, 2))
	pirate.show_selected(other.id)
	assert_object(pirate.button_for(FeastSystem.HOLD)).is_null()


func _menu() -> PortActions:
	var menu: PortActions = auto_free(
		(load("res://game/ports/port_actions.tscn") as PackedScene).instantiate()
	)
	add_child(menu)
	return menu
