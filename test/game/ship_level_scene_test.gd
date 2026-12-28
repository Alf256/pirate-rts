extends GdUnitTestSuite
## Affichage du niveau des navires.


func test_the_pointer_tells_the_name_and_the_level_from_level_two() -> void:
	var ship := Ship.new()
	ship.ship_name = "Le Mistral"
	assert_str(SeaHover.describe_ship(ship, PlayerView.new())).is_equal("Le Mistral")
	ship.level = 2
	ship.is_repairing = true
	assert_str(SeaHover.describe_ship(ship, PlayerView.new())).is_equal(
		"Le Mistral\nNiv. 2\nEn réparation"
	)


func test_the_panel_tells_what_is_missing_for_the_next_level() -> void:
	var panel: ShipPanel = auto_free(preload("res://game/ships/ship_panel.tscn").instantiate())
	add_child(panel)
	var balance := Balance.new()
	var ship := Ship.new()
	ship.id = 7
	ship.gain_experience(balance)
	var view := PlayerView.new()
	view.player_id = 1
	view.players[1] = Player.new()
	ship.owner_id = 1
	view.ships[7] = ship
	panel.show_view(view)
	assert_bool(panel.visible).is_false()
	panel.set_selected([7])
	assert_bool(panel.visible).is_true()
	var levels: Label = panel.get_node("%Level")
	assert_str(levels.text).contains("1/%d" % balance.ship_level_experience[0])
	var state: Label = panel.get_node("%State")
	assert_str(state.text).not_contains("reposé")
	ship.crew_rest = 1
	panel.show_view(view)
	assert_str(state.text).contains("Équipage reposé : +4 % de chance d'aborder")
	while ship.level <= balance.ship_level_experience.size():
		ship.gain_experience(balance)
	panel.show_view(view)
	assert_str(levels.text).contains("maximum")
	view.ships.clear()
	panel.show_view(view)
	assert_bool(panel.visible).is_false()
