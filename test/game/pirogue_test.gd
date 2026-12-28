extends GdUnitTestSuite
## Les pirogues à l'écran : leur modèle, leurs gestes, et une fiche sans canon.

const SHIP: PackedScene = preload("res://game/ships/ship_node.tscn")
const ISLANDER: int = Faction.ISLANDER


func test_each_pirogue_has_its_own_model_and_portrait() -> void:
	assert_int(ShipModels.look_of(ShipType.PIROGUE, ISLANDER)).is_equal(ShipModels.Look.GREAT_PIROGUE)
	assert_int(ShipModels.look_of(ShipType.PIROGUE, ISLANDER, ShipClass.SMALL)).is_equal(
		ShipModels.Look.OUTRIGGER
	)
	assert_int(ShipModels.look_of(ShipType.PIROGUE, ISLANDER, ShipClass.FISHING_BOAT)).is_equal(
		ShipModels.Look.FISHING_CANOE
	)
	for faction: int in [ISLANDER, Faction.PIRATE]:
		for ship_class: int in [ShipClass.NONE, ShipClass.SMALL]:
			assert_object(Portraits.ship(ShipType.PIROGUE, faction, ship_class)).is_not_null()


## Rien ne manque à un navire pris, ni à un gros navire mené par des Indigènes.
func test_any_ship_can_change_hands() -> void:
	var node: ShipNode = _node()
	for faction: int in Lobby.FACTIONS:
		for type: int in ShipType.ALL:
			for ship_class: int in [ShipClass.NONE, ShipClass.SMALL, ShipClass.FRIGATE]:
				node.set_look(type, faction, ship_class)
				node.show_modules([ShipModule.REINFORCED_SAILS])
				node.show_guns({})
	assert_object(node._crew).is_not_null()


func test_rowers_paddle_only_under_way() -> void:
	for ship_class: int in [ShipClass.NONE, ShipClass.SMALL]:
		var node: ShipNode = _node()
		node.set_look(ShipType.PIROGUE, ISLANDER, ship_class)
		node.add_sample(0.0, _ship_at(Vector2.ZERO))
		node.show_at(0.0)
		assert_bool(node._canoe.is_busy()).is_false()
		node.add_sample(1.0, _ship_at(Vector2(15, 0)))
		node.show_at(0.5)
		assert_bool(node._canoe.is_busy()).is_true()
		assert_bool(node._canoe._player.is_playing()).is_true()
		node.show_at(3.0)
		assert_bool(node._canoe.is_busy()).is_false()


func test_the_great_pirogue_flies_no_pirate_pennant() -> void:
	var node: ShipNode = _node()
	node.set_look(ShipType.PIROGUE, ISLANDER)
	var ship: Ship = _ship_at(Vector2.ZERO)
	ship.type = ShipType.PIROGUE
	ship.is_flagship = true
	node.show_flagship(ship, ISLANDER)
	assert_object(node._pennant).is_null()
	node.point_at(true)
	assert_bool(node._flagship_icon.visible).is_true()


func test_the_fisher_hauls_only_his_net() -> void:
	var node: ShipNode = _node()
	node.set_look(ShipType.PIROGUE, ISLANDER, ShipClass.FISHING_BOAT)
	node.add_sample(0.0, _ship_at(Vector2.ZERO))
	node.add_sample(1.0, _ship_at(Vector2(15, 0)))
	node.show_at(0.5)
	assert_bool(node._canoe.is_busy()).is_false()
	node.show_net(true)
	node.show_at(0.6)
	assert_bool(node._canoe.is_busy()).is_true()


func test_a_pirogue_at_anchor_does_not_fail() -> void:
	var node: ShipNode = _node()
	node.set_look(ShipType.PIROGUE, ISLANDER, ShipClass.SMALL)
	node.add_sample(0.0, _ship_at(Vector2.ZERO))
	node.show_anchor(0.0)
	node.show_at(0.0)
	node.show_anchor(1.0)
	node.show_at(1.0)
	assert_object(node._anchor).is_null()


func test_a_pirogue_is_built_from_a_hollowed_trunk() -> void:
	var slip: ShipSlip = auto_free(ShipSlip.new())
	add_child(slip)
	slip.build(ISLANDER)
	var trunk: Node3D = slip._frame.find_child("stage_1_1", true, false)
	var hull: Node3D = slip._frame.find_child("stage_2_2", true, false)
	slip.show_progress(0.1)
	assert_bool(trunk.visible).is_true()
	assert_bool(hull.visible).is_false()
	slip.show_progress(0.3)
	assert_bool(trunk.visible).is_false()
	assert_bool(hull.visible).is_true()
	assert_bool(slip._ship.visible).is_false()
	slip.show_progress(0.95)
	assert_bool(hull.visible).is_false()
	assert_bool(slip._ship.visible).is_true()
	assert_bool((slip._ship.find_child("rower_1", true, false) as Node3D).visible).is_false()


func test_nothing_in_its_card_speaks_of_guns() -> void:
	var state := Match.new(Balance.new(), 1000)
	state.add_player(1, ISLANDER)
	var ships: Array[Ship] = [
		state.add_ship(1, Vector2.ZERO), state.add_ship(1, Vector2(40, 0), 0.0, ShipClass.SMALL),
	]
	ships[0].is_flagship = true
	# De quoi choisir une amélioration, et une classe si elle en avait une.
	ships[1].gain_experience(state.balance, 20)
	var panel: ShipPanel = auto_free(_scene("ship_panel"))
	add_child(panel)
	var controls: FireControls = auto_free(_scene("fire_controls"))
	add_child(controls)
	controls.setup(SeaMap.open_sea())
	var help: ShipHelp = auto_free(ShipHelp.new())
	add_child(help)
	var view: PlayerView = PlayerView.from_dict(PlayerView.capture(state, 1).to_dict())
	for part: Node in [panel, controls, help]:
		part.show_view(view)
	# L'onglet des armes était ouvert pour un autre navire.
	panel.show_tab(ShipPanel.Tab.ARMS)
	for ship: Ship in ships:
		for part: Node in [panel, controls, help]:
			part.set_selected([ship.id] as Array[int])
		assert_bool((panel._tabs[ShipPanel.Tab.ARMS] as Control).visible).is_false()
		assert_bool((panel._pages[ShipPanel.Tab.ARMS] as Control).visible).is_false()
		assert_bool((panel._pages[ShipPanel.Tab.STATS] as Control).visible).is_true()
		assert_bool(panel._class_choice.visible).is_false()
		for root: Node in [panel, controls]:
			for word: Control in root.find_children("*", "Control", true, false):
				if word.is_visible_in_tree() and (word is Label or word is Button):
					assert_str(word.get("text") + word.tooltip_text).not_contains("anon")
		assert_bool((controls.get_node("%Stances") as Control).visible).is_false()
		assert_bool((controls.get_node("%Fire") as Control).visible).is_false()
		assert_str(help.tooltip_text).contains("aborder").not_contains("couler")


func _scene(scene_name: String) -> Node:
	return (load("res://game/ships/%s.tscn" % scene_name) as PackedScene).instantiate()


func _node() -> ShipNode:
	var node: ShipNode = auto_free(SHIP.instantiate())
	add_child(node)
	return node


func _ship_at(place: Vector2) -> Ship:
	var ship := Ship.new()
	ship.position = place
	return ship
