extends GdUnitTestSuite
## Navires sans joueur et route des quêtes maritimes à l'écran.

var _state: Match
var _player: Player


func before_test() -> void:
	_state = Match.new(Balance.new(), 1000)
	_player = _state.add_player(1, Faction.PIRATE)
	_state.add_player(2, Faction.FRENCH)
	_state.add_port(1, Vector2.ZERO)


func test_the_route_is_drawn_for_its_hunter_only_and_fades_with_the_quest() -> void:
	var route: SeaRoute = auto_free(preload("res://game/quests/sea_route.tscn").instantiate())
	add_child(route)
	var quest: Quest = _state.balance.quest_kind(&"convoy").quest_after(0, 3)
	_player.quests.append(quest)
	route.show_view(PlayerView.capture(_state, 1))
	assert_object(route.mesh).is_null()
	quest.route = [Vector2(-100, 0), Vector2(0, 0), Vector2(0, 100)]
	route.show_view(PlayerView.capture(_state, 1))
	assert_object(route.mesh).is_not_null()
	route.show_view(PlayerView.capture(_state, 2))
	assert_object(route.mesh).is_null()
	route.show_view(PlayerView.capture(_state, 1))
	_player.quests.clear()
	route.show_view(PlayerView.capture(_state, 1))
	assert_object(route.mesh).is_null()


func test_dashes_stay_on_the_route() -> void:
	var dashes: Array[PackedVector2Array] = SeaRoute.dashes([Vector2.ZERO, Vector2(30, 0)])
	assert_int(dashes.size()).is_equal(2)
	assert_vector(dashes[-1][1]).is_equal(Vector2(30, 0))


func test_ships_without_a_player_say_what_they_are() -> void:
	var fleet: FleetDisplay = auto_free(FleetDisplay.new())
	add_child(fleet)
	for side: int in Neutral.NAMES:
		_state.add_ship(side, Vector2(20.0 * side, 0), 0.0, ShipClass.GALLEON)
	fleet.show_view(PlayerView.capture(_state, 1))
	var labels: Array = fleet.find_children("*", "Label3D", true, false).filter(
		func(label: Label3D) -> bool: return label.visible
	).map(func(label: Label3D) -> String: return label.text)
	assert_array(labels).contains(Neutral.NAMES.values())
