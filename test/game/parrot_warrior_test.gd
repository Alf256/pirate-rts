extends GdUnitTestSuite
## Le guerrier perroquet à l'écran : ses gestes, sa fiche, et le menu de son village.

const CLUB: int = SoldiersWeapon.WAR_CLUB


func test_he_waits_walks_strikes_and_falls() -> void:
	var node: SoldiersNode = _node()
	var warrior: ParrotWarrior = node._warrior
	_wait(node, 0.2)
	assert_str(warrior.gesture()).is_equal("idle")
	node.show_place(Vector3(20, 0, 0))
	_wait(node, 0.2)
	assert_str(warrior.gesture()).is_equal("walk")
	_wait(node, 5.0)
	assert_str(warrior.gesture()).is_equal("idle")
	node.fire(Vector2(0, 1))
	assert_str(warrior.gesture()).is_equal("attack")
	_wait(node, 0.1)
	assert_str(warrior.gesture()).is_equal("attack")
	node.show_count(0)
	assert_int(node.standing_count()).is_equal(0)
	_wait(node, SoldiersNode.FALLING)
	assert_float(warrior.rotation.z).is_equal_approx(PI / 2.0, 0.01)
	assert_bool(warrior.visible).is_true()
	_wait(node, SoldiersNode.SUNK)
	assert_bool(warrior.visible).is_false()


func test_the_village_menu_recruits_and_his_card_counts_the_others() -> void:
	var state := Match.new(Balance.new(), 1000)
	state.add_player(1, Faction.ISLANDER)
	state.add_player(2, Faction.FRENCH)
	var village: Port = state.add_port(1, Vector2.ZERO)
	var target: Port = state.add_port(2, Vector2(300, 0))
	village.stockpile = {Goods.FOOD: 3}
	village.happiness.points = 20
	var warrior: Soldiers = state.add_soldiers(1, target.position + Vector2(18, 0))
	var view: PlayerView = PlayerView.from_dict(PlayerView.capture(state, 1).to_dict())
	var actions: Array[BarAction] = BarracksActions.of(view, view.ports[village.id], Building.FORT)
	assert_int(actions.size()).is_equal(1)
	assert_str(actions[0].refusal).is_empty()
	assert_str(actions[0].order.type).is_equal(SoldiersSystem.RECRUIT)
	# Un Fort pris se répare et s'améliore encore.
	village.add_building(Building.FORT, Vector2(40, 0))
	view = PlayerView.from_dict(PlayerView.capture(state, 1).to_dict())
	assert_int(BarracksActions.of(view, view.ports[village.id], Building.FORT).size()).is_equal(2)
	var panel: SoldiersPanel = auto_free(
		(load("res://game/soldiers/soldiers_panel.tscn") as PackedScene).instantiate()
	)
	add_child(panel)
	panel.show_view(view)
	panel.show_selected([warrior.id] as Array[int])
	assert_str((panel.get_node("%SoldiersName") as Label).text).is_equal("Guerrier perroquet")
	assert_str((panel.get_node("%SoldiersState") as Label).text).is_equal(
		"trop peu pour prendre le port : 1/3"
	)


func _node() -> SoldiersNode:
	var node: SoldiersNode = auto_free(
		(load("res://game/soldiers/soldiers_node.tscn") as PackedScene).instantiate()
	)
	add_child(node)
	node.set_process(false)
	node.set_unit(Faction.ISLANDER, CLUB)
	node.show_count(1, true)
	node.show_weapon(SoldiersDisplay.STANCES[CLUB])
	return node


func _wait(node: SoldiersNode, time: float) -> void:
	for _step: int in roundi(time / 0.05):
		node._warrior._player.advance(0.05)
		node._process(0.05)
