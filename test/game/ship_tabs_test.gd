extends GdUnitTestSuite
## Les trois onglets d'un navire sélectionné : caractéristiques, cale, armes.

var _state: Match
var _simulation: Simulation
var _panel: ShipPanel


func before_test() -> void:
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(60, 0), Vector2(90, 0)], 1000,
		SeaMap.open_sea(), [Vector2.ZERO, Vector2(900, 60)]
	))
	_state = _simulation._state
	_panel = auto_free((load("res://game/ships/ship_panel.tscn") as PackedScene).instantiate())
	add_child(_panel)


func test_the_three_tabs_work_for_every_class_and_a_raft() -> void:
	var ships: Array[Ship] = []
	for ship_class: int in [ShipClass.SMALL] + ShipClass.CHOICES:
		ships.append(_state.add_ship(1, Vector2(200, 30 * ships.size()), 0.0, ship_class))
	ships.append(_state.ships.values()[0])
	var raft: Ship = _state.add_ship(1, Vector2(300, 0))
	raft.is_flagship = true
	raft.is_raft = true
	ships.append(raft)
	for ship: Ship in ships:
		_show(ship)
		for tab: ShipPanel.Tab in ShipPanel.Tab.values():
			_press(tab)
			assert_int(_open_pages()).is_equal(1)
			assert_bool((_panel._pages[tab] as Control).is_visible_in_tree()).is_true()
			var words: Array[Node] = _panel._pages[tab].find_children("*", "Label", true, false).filter(
				func(label: Label) -> bool:
					return label.is_visible_in_tree() and not label.text.is_empty()
			)
			assert_array(words).override_failure_message(
				"%s, onglet %d vide" % [ShipClass.name_of(ship), tab]
			).is_not_empty()
	assert_str(_text("GunsText")).is_equal("Un radeau n'a pas de canons")
	assert_str(_text("Room")).is_equal("Un radeau n'a pas de cale")
	_show(ships[ShipClass.CHOICES.find(ShipClass.WHALER) + 1])
	assert_str(_text("GunsText")).contains("baleinier")


func test_the_chosen_tab_stays_open_from_ship_to_ship() -> void:
	var one: Ship = _state.add_ship(1, Vector2(200, 0))
	var two: Ship = _state.add_ship(1, Vector2(200, 60), 0.0, ShipClass.WHALER)
	_show(one)
	_press(ShipPanel.Tab.HOLD)
	_show(two)
	assert_bool((_panel._pages[ShipPanel.Tab.HOLD] as Control).is_visible_in_tree()).is_true()
	_panel.set_selected([one.id, two.id])
	_panel.set_selected([])
	_panel.set_selected([one.id])
	assert_bool((_panel._pages[ShipPanel.Tab.HOLD] as Control).is_visible_in_tree()).is_true()


func test_the_hold_tells_what_is_aboard_and_what_is_free() -> void:
	var ship: Ship = _state.add_ship(1, Vector2(200, 0), 0.0, ShipClass.GALLEON)
	var holds: int = _state.balance.holds_of(ship)
	_show(ship)
	assert_str(_text("Room")).is_equal("Cale vide, %d places" % holds)
	ship.hold = [Goods.RUM]
	_show(ship)
	assert_str(_text("Room")).contains("Cale 1/%d" % holds).contains("libre")
	ship.hold.resize(holds)
	ship.hold.fill(Goods.RUM)
	_show(ship)
	assert_str(_text("Room")).contains("pleine")
	assert_str((_panel.get_node("%Hold") as GoodsCounts).text_for(Goods.RUM)).is_equal("Rhum ×%d" % holds)


func test_at_sea_the_arms_are_told_and_the_way_to_a_yard() -> void:
	var ship: Ship = _state.add_ship(1, Vector2(400, 0), 0.0, ShipClass.FRIGATE)
	ship.guns = {GunType.HEAVY_CANNON: 5, GunType.GREAT_CULVERIN: 3}
	ship.shots = {Ammo.ROUND_SHOT: 120, Ammo.CHAIN_SHOT: 30}
	ship.powder = 90
	_show(ship)
	assert_str(_text("GunsText")).contains("8/15 canons").contains("5 × Canon de 24 livres")
	assert_str(_text("ShotsText")).contains("120 boulets pleins, 30 boulets chaînés, poudre pour 90 tirs")
	assert_str(_text("YardText")).contains("chantier naval")
	ship.shots.clear()
	ship.powder = 0
	_show(ship)
	assert_str(_text("ShotsText")).contains("aucun boulet, aucune poudre")


func test_a_choice_to_make_shows_from_the_other_tabs() -> void:
	var ship: Ship = _state.add_ship(1, Vector2(200, 0), 0.0, ShipClass.WHALER)
	_show(ship)
	_press(ShipPanel.Tab.ARMS)
	var stats: Button = _panel._tabs[ShipPanel.Tab.STATS]
	assert_that(stats.modulate).is_equal(Color.WHITE)
	ship.gain_experience(_state.balance, 9)
	_show(ship)
	assert_that(stats.modulate).is_equal(ShipPanel.WAITING_COLOR)


## Même désigné, le navire d'un adversaire n'ouvre rien.
func test_a_rival_ship_never_opens_the_panel() -> void:
	var rival: Ship = _state.add_ship(2, Vector2(70, 0))
	_show(rival)
	assert_bool(_panel._view.ships.has(rival.id)).is_true()
	assert_bool(_panel.visible).is_false()


func _show(ship: Ship) -> void:
	_panel.set_selected([ship.id])
	_panel.show_view(PlayerView.from_dict(_simulation.view_for(1).to_dict()))


func _press(tab: ShipPanel.Tab) -> void:
	(_panel._tabs[tab] as Button).pressed.emit()


func _open_pages() -> int:
	return _panel._pages.filter(func(page: Control) -> bool: return page.visible).size()


func _text(label: String) -> String:
	return (_panel.get_node("%" + label) as Label).text
