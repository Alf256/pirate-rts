extends GdUnitTestSuite
## Le dresseur et ses ouistitis à l'écran : gestes, butin, fiche et bouton de remplacement.


func test_a_trainer_sends_and_his_shoulder_empties() -> void:
	var node: SoldiersNode = auto_free(
		(load("res://game/soldiers/soldiers_node.tscn") as PackedScene).instantiate()
	)
	add_child(node)
	node.set_process(false)
	node.set_unit(Faction.ISLANDER, SoldiersWeapon.MARMOSETS)
	node.show_count(1, true)
	node.show_marmosets(2)
	node._process(0.1)
	assert_str(node._lone.gesture()).is_equal("idle")
	node.show_marmosets(1)
	assert_str(node._lone.gesture()).is_equal("send")
	assert_bool(node._lone._pet.visible).is_true()
	node.show_marmosets(0)
	assert_bool(node._lone._pet.visible).is_false()


func test_a_marmoset_runs_grabs_and_shows_its_loot() -> void:
	var display: MarmosetDisplay = auto_free(MarmosetDisplay.new())
	add_child(display)
	display.setup(func(_point: Vector2) -> float: return 0.0)
	var view := PlayerView.new()
	var marmoset := Marmoset.new()
	marmoset.id = 7
	view.marmosets[7] = marmoset
	display.show_view(view)
	var node: MarmosetNode = display.node_for(7)
	node.set_process(false)
	marmoset.position = Vector2(10, 0)
	display.show_view(view)
	node._process(0.05)
	assert_str(node.gesture()).starts_with("run")
	assert_bool(node._loot.visible).is_false()
	for _step: int in 60:
		node._process(0.1)
	marmoset.is_grabbing = true
	display.show_view(view)
	node._process(0.05)
	assert_str(node.gesture()).is_equal("grab")
	marmoset.is_grabbing = false
	marmoset.load_up(Goods.WOOD)
	display.show_view(view)
	node._process(0.05)
	assert_bool(node._loot.visible).is_true()
	view.marmosets.clear()
	display.show_view(view)
	assert_object(display.node_for(7)).is_null()


func test_his_card_tells_marmosets_loot_and_offers_a_new_one() -> void:
	var state := Match.new(Balance.new(), 1000)
	state.add_player(1, Faction.ISLANDER)
	var village: Port = state.add_port(1, Vector2.ZERO)
	village.happiness.points = 3
	var trainer: Soldiers = state.add_soldiers(1, Vector2(15, 0), SoldiersWeapon.MARMOSETS)
	trainer.marmosets = 0
	trainer.loot = [Goods.WOOD]
	var marmoset := Marmoset.new()
	marmoset.id = state.new_id()
	marmoset.owner_id = 1
	marmoset.trainer_id = trainer.id
	state.marmosets[marmoset.id] = marmoset
	var panel: SoldiersPanel = auto_free(
		(load("res://game/soldiers/soldiers_panel.tscn") as PackedScene).instantiate()
	)
	add_child(panel)
	panel.show_view(PlayerView.from_dict(PlayerView.capture(state, 1).to_dict()))
	panel.show_selected([trainer.id] as Array[int])
	assert_str((panel.get_node("%SoldiersName") as Label).text).is_equal("Dresseur de ouistitis")
	assert_str((panel.get_node("%SoldiersState") as Label).text).is_equal(
		"0 ouistiti, 1 parti voler  ·  butin : 1 bois  ·  à l'arrêt"
	)
	var orders: Array[Order] = []
	panel.order_given.connect(func(order: Order) -> void: orders.append(order))
	panel._ask_refill()
	assert_int(orders.size()).is_equal(1)
	assert_str(orders[0].type).is_equal(MarmosetSystem.REPLACE)
