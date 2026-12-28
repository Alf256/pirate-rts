extends GdUnitTestSuite
## Le bonheur dans la barre du haut.


func test_only_islanders_see_it() -> void:
	for faction: int in [Faction.ISLANDER, Faction.FRENCH]:
		var state: Match = _match(faction)
		var panel: ScorePanel = auto_free(preload("res://game/score/score_panel.tscn").instantiate())
		add_child(panel)
		panel.show_view(PlayerView.capture(state, 1))
		var count: HappinessCount = panel.get_node("%Happiness")
		assert_bool(count.visible).is_equal(faction == Faction.ISLANDER)


func test_the_tooltip_tells_the_wait_and_its_cause() -> void:
	var state: Match = _match(Faction.ISLANDER)
	state.players[1].happiness.points = 12
	state.players[1].happiness.waited = 10.0
	assert_str(HappinessCount.describe(PlayerView.capture(state, 1))).is_equal(
		"Bonheur : 12\nProchain point dans 0:20\nAttente : 0:30 par point"
	)
	var cart := FarmCart.new()
	cart.id = state.new_id()
	cart.owner_id = 1
	cart.port_id = state.ports_of(1)[0].id
	cart.goods = Goods.FOOD
	cart.is_loading = true
	cart.hands = 2
	state.farm_carts[cart.id] = cart
	assert_str(HappinessCount.describe(PlayerView.capture(state, 1))).contains(
		"Prochain point dans 0:30"
	).contains("dont 0:10 pour 1 exploitation au travail")
	TestMaps.start_works(
		state, state.ports_of(1)[0], Worksite.Kind.BUILDING, Vector2(20, 0), Building.WAREHOUSE
	)
	assert_str(HappinessCount.describe(PlayerView.capture(state, 1))).contains(
		"À l'arrêt : un chantier est en cours"
	)


func test_a_price_in_happiness_shows_on_a_button() -> void:
	var counts: GoodsCounts = auto_free(GoodsCounts.new())
	add_child(counts)
	counts.show_counts({Goods.HAPPINESS: "5"})
	assert_str(counts.text_for(Goods.HAPPINESS)).is_equal("5")


func test_the_top_bar_fits_the_screen_and_shows_stolen_goods() -> void:
	var state: Match = _match(Faction.ISLANDER)
	state.add_player(2, Faction.PIRATE)
	state.add_player(3, Faction.SPANISH)
	for id: int in [1, 2, 3]:
		state.add_score(id, 1850)
	var port: Port = state.ports_of(1)[0]
	port.port_name = "Pueblo del Colibrí"
	port.stockpile[Goods.GOLD] = 12
	var panel: ScorePanel = auto_free(preload("res://game/score/score_panel.tscn").instantiate())
	add_child(panel)
	panel.show_view(PlayerView.capture(state, 1))
	var counts: GoodsCounts = panel.get_node("%Totals")
	assert_str(counts.text_for(Goods.GOLD)).is_equal("12")
	assert_str(counts.text_for(Goods.FOOD)).is_equal("0")
	assert_str(counts.text_for(Goods.RUM)).is_empty()
	assert_float(
		(panel.get_node("Background") as Control).get_combined_minimum_size().x
	).is_less_equal(1280.0)


func _match(faction: int) -> Match:
	var state := Match.new(Balance.new(), 1000)
	state.add_player(1, faction)
	state.add_port(1, Vector2.ZERO)
	return state
