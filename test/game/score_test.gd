extends GdUnitTestSuite
## Tableau des scores et écran de fin.


func test_panel_shows_every_score_and_own_limits() -> void:
	var state := Match.new(Balance.new(), 1000)
	state.add_player(1, Faction.FRENCH)
	state.add_player(2, Faction.PIRATE)
	state.add_ship(1, Vector2.ZERO)
	state.add_port(1, Vector2.ZERO)
	state.add_score(2, 250)
	var panel: ScorePanel = auto_free(preload("res://game/score/score_panel.tscn").instantiate())
	add_child(panel)
	panel.show_view(PlayerView.capture(state, 1))
	var texts: String = _texts(panel)
	assert_str(texts).contains("Français 0").contains("Pirates 250").contains("Objectif 1000")
	assert_str(texts).contains("Navires 1/3").contains("Ports 1/2")

	assert_bool((panel.get_node("%Notice") as Label).visible).is_false()
	for event: MatchEvent in state.take_events(2):
		panel.show_event(event)
	assert_bool((panel.get_node("%Notice") as Label).visible).is_true()
	assert_str((panel.get_node("%Notice") as Label).text).contains("4 navires et 3 ports")


func test_points_are_announced_with_their_origin(
	type: StringName, words: String, _test_parameters := [
		[FoundingSystem.FOUNDED, "Port-Margot est fondé : +50 points"],
		[TradingPostSystem.SHIPPED, "Commande de la métropole expédiée : +50 points"],
		[VoyageSystem.EXPORTED, "Cargaison partie pour l'Europe : +50 points"],
	]
) -> void:
	var panel: ScorePanel = auto_free(preload("res://game/score/score_panel.tscn").instantiate())
	add_child(panel)
	panel.show_event(MatchEvent.create(type, {
		"position": Vector2.ZERO, "points": 50, "port_name": "Port-Margot",
	}))
	assert_str((panel.get_node("%Notice") as Label).text).is_equal(words)


func test_result_depends_on_the_player(
	player_id: int,
	scores: Array,
	title: String,
	ranking: String,
	_test_parameters := [
		[1, [200, 50], "Victoire !", "1.  Français (vous)  —  200 points"],
		[2, [200, 50], "Les Français ont gagné", "2.  Pirates (vous)  —  50 points"],
		[1, [200, 200], "Égalité entre les Français et les Pirates", "1.  Pirates  —  200"],
	]
) -> void:
	var screen: VictoryScreen = auto_free(
		preload("res://ui/victory_screen.tscn").instantiate()
	)
	add_child(screen)
	screen.show_result(MatchEvent.create(VictorySystem.MATCH_OVER, {
		"player_id": player_id,
		"ranking": [
			{"player_id": 1, "faction": Faction.FRENCH, "score": scores[0]},
			{"player_id": 2, "faction": Faction.PIRATE, "score": scores[1]},
		],
	}))
	assert_str((screen.get_node("%Title") as Label).text).is_equal(title)
	assert_str((screen.get_node("%Ranking") as Label).text).contains(ranking)


func _texts(root: Node) -> String:
	var texts: Array[String] = []
	for label: Label in root.find_children("*", "Label", true, false):
		texts.append(label.text)
	return "\n".join(texts)
