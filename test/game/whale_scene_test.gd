extends GdUnitTestSuite
## La baleine à l'écran : son souffle, sa plongée, les baleinières et le clic droit.

var _simulation: Simulation
var _state: Match
var _ship: Ship
var _whale: Whale


func before_test() -> void:
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2(60, 0), Vector2(900, 0)], 1000,
		SeaMap.open_sea(), [Vector2.ZERO, Vector2(900, 60)]
	))
	_state = _simulation._state
	_ship = _state.add_ship(1, Vector2(200, 0), 0.0, ShipClass.WHALER)
	_whale = Whale.new()
	_whale.id = -1
	_whale.position = Vector2(220, 0)
	_whale.home = _whale.position
	_whale.phase_left = 1000.0
	_state.whales[_whale.id] = _whale


func test_a_whale_blows_dives_then_leaps_out_of_the_water() -> void:
	var node: WhaleNode = auto_free(WhaleNode.new())
	add_child(node)
	assert_float(node.pose(0, 16.0).origin.y).is_less(-8.0)
	assert_array(node.bursts(16.0)).is_empty()
	assert_float(node.pose(0, 20.5).origin.y).is_less(0.0)
	node.is_breaching = true
	assert_float(node.pose(0, 20.5).origin.y).is_greater(3.0)
	assert_array(node.bursts(21.5)).is_not_empty()


## La baleine à bosse souffle large, la bleue haut et droit, le cachalot court et penché.
func test_each_breed_has_its_own_shape_and_blow() -> void:
	seed(1)
	var blows: Dictionary[int, AABB] = {}
	var meshes: Array[Mesh] = []
	for breed: int in WhaleBreed.ALL:
		var node: WhaleNode = auto_free(WhaleNode.new())
		add_child(node)
		node.wear(breed)
		_swim_until_it_blows(node)
		var vent: Vector3 = node.vent()
		for _step: int in 40:
			node.advance(1.0 / 60.0, 0.0)
		blows[breed] = _cloud(node, vent)
		meshes.append(node.multimesh.mesh)
		assert_float(node.pose(0, 16.0).origin.y).is_less(-8.0)
	assert_int(meshes.size()).is_equal(3)
	assert_object(meshes[0]).is_not_same(meshes[1])
	assert_object(meshes[1]).is_not_same(meshes[2])
	assert_float(blows[WhaleBreed.BLUE].size.y).is_greater(blows[WhaleBreed.HUMPBACK].size.y * 1.5)
	assert_float(blows[WhaleBreed.HUMPBACK].size.x).is_greater(blows[WhaleBreed.BLUE].size.x)
	assert_float(blows[WhaleBreed.SPERM].get_center().x).is_greater(
		blows[WhaleBreed.HUMPBACK].get_center().x + 0.5
	)


## La vapeur sort de l'évent, là où le corps plié l'a mené, et jamais sous l'eau.
func test_it_blows_from_its_blowhole_and_never_under_water() -> void:
	for breed: int in WhaleBreed.ALL:
		for dive_at: float in [5.0, 9.0, 12.8]:
			var node: WhaleNode = auto_free(WhaleNode.new())
			add_child(node)
			node.wear(breed)
			node.show_whale(_whale, 0.0)
			var known: Array[WhaleBlow.Puff] = []
			var time: float = 0.0
			while time < 34.0:
				time += 1.0 / 60.0
				_whale.position.x += 0.04
				_whale.is_under = time > dive_at and time < dive_at + 14.0
				node.show_whale(_whale, time)
				node.advance(1.0 / 60.0, time)
				for puff: WhaleBlow.Puff in node._blow.puffs:
					if puff not in known:
						known.append(puff)
						assert_float(puff.birth.distance_to(node.vent())).is_less(0.001)
						assert_float(puff.birth.y).is_greater(0.0)
			assert_int(known.size()).is_greater(WhaleBlow.PUFFS)


## Le dos sort de l'eau, le reste du corps reste dessous.
func test_only_the_back_shows_while_it_swims() -> void:
	var node: WhaleNode = auto_free(WhaleNode.new())
	for moment: int in 9:
		var middle: float = node.pose(0, float(moment)).origin.y
		assert_float(middle).is_less(0.0)
		for breed: int in WhaleBreed.ALL:
			assert_float(middle).is_greater(-0.5 * Carcass.GIRTHS[breed])


## La tête mène, la queue suit : le dos s'arrondit, puis la queue sort la dernière. À tout
## moment de sa nage où elle plonge.
func test_its_body_bends_as_it_dives() -> void:
	for beat: float in _beats():
		var dive: Vector2 = _dive(WhaleBreed.HUMPBACK, beat)
		assert_float(rad_to_deg(dive.x)).is_greater(20.0)
		assert_float(dive.y).is_greater(0.5)


## La baleine à bosse fait le gros dos : elle se plie plus que la baleine bleue.
func test_a_humpback_dives_with_a_rounder_back() -> void:
	var humpback: float = 0.0
	var blue: float = 0.0
	for beat: float in _beats():
		var round_bend: float = _dive(WhaleBreed.HUMPBACK, beat).x
		var long_bend: float = _dive(WhaleBreed.BLUE, beat).x
		assert_float(round_bend).is_greater(long_bend)
		humpback += round_bend
		blue += long_bend
	assert_float(humpback / blue).is_greater(1.2)


## Un sillage en surface, qui s'efface quand elle s'enfonce, et aucun de loin.
func test_a_wake_follows_it_only_at_the_surface() -> void:
	var node: WhaleNode = auto_free(WhaleNode.new())
	add_child(node)
	node.cycle = 0.0
	var time: float = 0.0
	for _step: int in 80:
		time += 0.05
		_whale.position.x += 0.12
		node.show_whale(_whale, time)
		node.advance(0.05, time)
	assert_float(node._wake.strength).is_greater(0.7)
	_whale.is_far = true
	for _step: int in 60:
		time += 0.05
		_whale.position.x += 0.12
		node.show_whale(_whale, time)
		node.advance(0.05, time)
	assert_bool(node._wake.visible).is_false()
	_whale.is_far = false
	node.show_whale(_whale, time)
	node.leave()
	for _step: int in 160:
		node.advance(0.05, time)
	assert_bool(node._wake.visible).is_false()


## Hors de vue, elle s'enfonce sur son élan au lieu de se figer.
func test_it_keeps_gliding_when_it_leaves_the_view() -> void:
	var node: WhaleNode = auto_free(WhaleNode.new())
	add_child(node)
	for step: int in 40:
		_whale.position.x += 0.12
		node.show_whale(_whale, step * 0.05)
		node.advance(0.05, step * 0.05)
	node.leave()
	var from: Vector3 = node.position
	var last: Vector3 = from
	for _step: int in 80:
		node.advance(0.1, 2.0)
		assert_float(node.position.distance_to(last)).is_between(0.18, 0.3)
		last = node.position
	assert_float(last.distance_to(from)).is_greater(14.0)


func test_it_comes_up_when_seen_and_dives_when_lost() -> void:
	var display: WhaleDisplay = _create_display()
	display.show_view(_simulation.view_for(1))
	var node: WhaleNode = display.node_for(_whale.id)
	assert_float(node.pose(0, node.cycle).origin.y).is_less(-8.0)
	_play(display, 10.0)
	assert_float(node.cycle).is_less(WhaleNode.DIVE_START)
	assert_float(node.pose(0, node.cycle).origin.y).is_greater(-2.0)
	_play(display, 30.0)
	assert_float(node.cycle).is_less(WhaleNode.DIVE_START)
	_whale.is_under = true
	display.show_view(_simulation.view_for(1))
	_play(display, 4.0)
	assert_object(display.node_for(_whale.id)).is_same(node)
	_play(display, 12.0)
	assert_object(display.node_for(_whale.id)).is_null()


## D'une image à l'autre, le corps ne saute jamais, quel que soit l'instant de la plongée.
func test_it_never_jerks_while_swimming_diving_or_leaping() -> void:
	for dive_at: float in [0.3, 1.7, 3.2, 5.0, 7.9]:
		for is_leap: bool in [false, true]:
			var node: WhaleNode = auto_free(WhaleNode.new())
			add_child(node)
			node.show_whale(_whale, 0.0)
			node.cycle = 0.0
			var time: float = 0.0
			var last: Vector3 = _bearing(node)
			var speed: float = 0.0
			while time < 45.0:
				time += 1.0 / 60.0
				node._is_under = time > 8.0 + dive_at and time < 24.0
				node.advance(1.0 / 60.0, 0.0)
				if node.cycle > WhaleNode.BOTTOM:
					node.is_breaching = is_leap
				var now: Vector3 = _bearing(node)
				# Au fond, le saut se prépare hors de vue.
				if now.x > -9.0 and last.x > -9.0:
					assert_float(absf(now.y - last.y)).is_less(1.2)
					assert_float(absf(now.x - last.x - speed)).is_less(0.03)
				speed = now.x - last.x
				last = now


## Le grand souffle vient quand elle perce la surface ; les suivants sont petits.
func test_its_biggest_blow_comes_as_it_surfaces() -> void:
	seed(1)
	for breed: int in WhaleBreed.ALL:
		var node: WhaleNode = auto_free(WhaleNode.new())
		add_child(node)
		node.wear(breed)
		_swim_until_it_blows(node)
		assert_float(node.cycle).is_between(WhaleNode.BOTTOM, WhaleNode.PERIOD)
		var first: float = node._blow._height
		while node._blow.is_blowing():
			node.advance(1.0 / 60.0, 0.0)
		_swim_until_it_blows(node)
		assert_float(node.cycle).is_less(WhaleNode.DIVE_START)
		assert_float(node._blow._height).is_less(first * 0.7)


## Plus rien ne sort quand elle plonge, mais la vapeur déjà lâchée reste en l'air, puis se dissipe.
func test_a_blow_ends_even_if_the_whale_dives() -> void:
	var node: WhaleNode = auto_free(WhaleNode.new())
	add_child(node)
	_swim_until_it_blows(node)
	node._is_under = true
	for _step: int in 60:
		node.advance(1.0 / 60.0, 0.0)
	assert_bool(node._blow.is_blowing()).is_false()
	assert_array(node._blow.puffs).is_not_empty()
	for _step: int in 180:
		node.advance(1.0 / 60.0, 0.0)
	assert_array(node._blow.puffs).is_empty()


func test_only_the_blow_shows_from_afar() -> void:
	var display: WhaleDisplay = _create_display()
	_ship.position = Vector2(220, -_state.balance.ship_vision - 20.0)
	display.show_view(_simulation.view_for(1))
	var node: WhaleNode = display.node_for(_whale.id)
	assert_int(node.multimesh.visible_instance_count).is_equal(0)
	assert_int(node._blow.material_override.render_priority).is_equal(SeaSpray.OVER_FOG)
	assert_bool(node._spray.visible).is_false()
	_ship.position = Vector2(200, 0)
	display.show_view(_simulation.view_for(1))
	assert_int(node.multimesh.visible_instance_count).is_equal(1)


func test_the_boats_row_throw_then_come_back_to_the_whaler() -> void:
	var boats: WhaleboatDisplay = _create_hunt()
	assert_int(boats._trips[_whale.id].boats.size()).is_equal(2)
	var boat: Whaleboat = boats._trips[_whale.id].boats[0]
	var whale: Vector3 = MapSpace.to_scene(_whale.position)
	var start: float = boat.position.distance_to(whale)
	for _step: int in 24:
		boats._process(0.2)
	assert_float(boat.position.distance_to(whale)).is_less(start - 5.0)
	assert_bool(boats._trips[_whale.id].has_thrown).is_true()
	_whale.hunter_id = 0
	boats.show_view(_simulation.view_for(1))
	assert_dict(boats._trips).is_empty()
	for _step: int in 100:
		boats._process(0.1)
	assert_array(boats._returning).is_empty()


## L'annonce arrive avant ou après la vue qui montre la baleine enfuie.
func test_a_capsized_boat_stays_until_it_is_recovered() -> void:
	for is_view_first: bool in [true, false]:
		_whale.hunter_id = 0
		var boats: WhaleboatDisplay = _create_hunt()
		var capsized := MatchEvent.create(WhalingSystem.CAPSIZED, {
			"position": Vector2(215, 0), "whale_id": _whale.id, "owner_id": 1,
		})
		if not is_view_first:
			boats.show_event(capsized)
		_whale.hunter_id = 0
		boats.show_view(_simulation.view_for(1))
		if is_view_first:
			boats.show_event(capsized)
		assert_int(boats._returning[0].boats.size()).is_equal(1)
		assert_bool(boats._capsized[0].boat.is_capsized()).is_true()
		boats._process(_state.balance.whaleboat_recovery_time - 1.0)
		assert_int(boats._capsized.size()).is_equal(1)
		boats._process(1.5)
		assert_array(boats._capsized).is_empty()


func test_two_circles_show_the_good_distance_of_the_tracked_whale() -> void:
	var boats: WhaleboatDisplay = _create_boats()
	boats.set_selected([_ship.id])
	boats.show_view(_simulation.view_for(1))
	assert_dict(boats._distances).is_empty()
	_ship.hunt_target_id = _whale.id
	boats.show_view(_simulation.view_for(1))
	assert_bool(boats._distances[_whale.id].is_good).is_true()
	_ship.position = Vector2(190, 0)
	boats.show_view(_simulation.view_for(1))
	assert_bool(boats._distances[_whale.id].is_good).is_false()
	boats.set_selected([])
	assert_dict(boats._distances).is_empty()


func test_the_button_tells_the_chance_or_why_not() -> void:
	var panel: ShipPanel = auto_free(
		(load("res://game/ships/ship_panel.tscn") as PackedScene).instantiate()
	)
	add_child(panel)
	var orders: Array[Order] = []
	panel.order_given.connect(func(order: Order) -> void: orders.append(order))
	panel.set_selected([_ship.id])
	panel.show_view(_simulation.view_for(1))
	var button: ActionButton = panel.get_node("%Whaleboats")
	assert_bool(button.visible).is_true()
	assert_bool(button.disabled).is_true()
	assert_str(button.tooltip_text).contains("Traquez d'abord")
	_ship.hunt_target_id = _whale.id
	panel.show_view(_simulation.view_for(1))
	assert_bool(button.disabled).is_false()
	assert_str((button.get_node("Content/Note") as Label).text).is_equal("50 %")
	button.pressed.emit()
	assert_str(orders[0].type).is_equal(WhalingSystem.LAUNCH)
	_ship.broken_boats = 2
	panel.show_view(_simulation.view_for(1))
	assert_bool(button.disabled).is_true()
	assert_str((panel.get_node("%State") as Label).text).contains("2 à réparer")
	_ship.ship_class = ShipClass.FRIGATE
	panel.show_view(_simulation.view_for(1))
	assert_bool(button.visible).is_false()


func test_a_caught_whale_moves_alongside_then_sinks() -> void:
	var fleet: FleetDisplay = auto_free(FleetDisplay.new())
	add_child(fleet)
	var display: WhaleDisplay = _create_display()
	_whale.hunter_id = _ship.id
	display.show_view(_simulation.view_for(1))
	_play(display, 5.0)
	_ship.flensing = Flensing.create(_state.balance, _whale, _ship)
	_state.whales.clear()
	display.show_view(_simulation.view_for(1))
	_play(display, 0.1)
	assert_object(display.node_for(_whale.id)).is_null()
	fleet.show_view(_simulation.view_for(1))
	var node: ShipNode = fleet.node_for(_ship.id)
	assert_int(node.carcass().breed).is_equal(_whale.breed)
	_ship.flensing.elapsed = _ship.flensing.time / 2.0
	fleet.show_view(_simulation.view_for(1))
	assert_float(node.carcass()._left).is_equal_approx(0.5, 0.01)
	_ship.flensing = null
	fleet.show_view(_simulation.view_for(1))
	node.carcass().advance(Carcass.SINK_TIME + 0.1)
	fleet.show_view(_simulation.view_for(1))
	assert_object(node.carcass()).is_null()


func test_the_button_cuts_the_ropes_while_flensing() -> void:
	var panel: ShipPanel = auto_free(
		(load("res://game/ships/ship_panel.tscn") as PackedScene).instantiate()
	)
	add_child(panel)
	var orders: Array[Order] = []
	panel.order_given.connect(func(order: Order) -> void: orders.append(order))
	_ship.flensing = Flensing.create(_state.balance, _whale, _ship)
	_ship.flensing.elapsed = 4.0
	panel.set_selected([_ship.id])
	panel.show_view(_simulation.view_for(1))
	var button: ActionButton = panel.get_node("%Whaleboats")
	assert_bool(button.disabled).is_false()
	assert_str((button.get_node("Content/Note") as Label).text).is_equal("encore 8 s")
	button.pressed.emit()
	assert_str(orders[0].type).is_equal(FlensingSystem.CUT)


func test_a_whaler_picks_an_upgrade_from_its_panel() -> void:
	var panel: ShipPanel = auto_free(
		(load("res://game/ships/ship_panel.tscn") as PackedScene).instantiate()
	)
	add_child(panel)
	var orders: Array[Order] = []
	panel.order_given.connect(func(order: Order) -> void: orders.append(order))
	panel.set_selected([_ship.id])
	panel.show_view(_simulation.view_for(1))
	var choice: ShipUpgradeChoice = panel.get_node("%ShipUpgradeChoice")
	assert_bool(choice.visible).is_false()
	_ship.gain_experience(_state.balance, 9)
	_ship.upgrades = [ShipUpgrade.HOLD, ShipUpgrade.HOLD]
	panel.show_view(_simulation.view_for(1))
	assert_bool(choice.visible).is_true()
	assert_bool((panel.get_node("%ModuleChoice") as Control).visible).is_false()
	assert_str((panel.get_node("%Modules") as Label).text).contains("Grande cale ×2").contains(
		"choisissez 1 amélioration"
	)
	assert_str((panel.get_node("%Level") as Label).text).contains("9/14")
	var button: ActionButton = choice.get_child(1)
	assert_str(button.tooltip_text).contains("Vitesse +10 %")
	button.pressed.emit()
	assert_str(orders[0].type).is_equal(ShipUpgradeSystem.ORDERS[ShipUpgrade.WINDWARD])


func test_the_boats_row_to_the_ship_they_board() -> void:
	var enemy: Ship = _state.add_ship(2, Vector2(200, 25), 0.0, ShipClass.FRIGATE)
	_ship.boats_out = 2
	_ship.boats_target_id = enemy.id
	_ship.boats_share = 0.1
	var boats: WhaleboatDisplay = _create_boats()
	var boat: Whaleboat = boats._trips[_ship.id].boats[0]
	for _step: int in 60:
		boats._process(0.1)
	assert_float(boat.position.distance_to(MapSpace.to_scene(enemy.position))).is_less(6.0)
	assert_bool(boats._trips[_ship.id].has_thrown).is_true()
	assert_bool(boat.has_struck()).is_false()
	boats.show_event(MatchEvent.create(BoardingSystem.REPELLED, {
		"ship_id": _ship.id, "owner_id": 1, "target_owner_id": 2, "position": Vector2(200, 20),
	}))
	assert_bool(boats._capsized[0].boat.is_capsized()).is_true()
	_ship.recall_boats()
	boats.show_view(_simulation.view_for(1))
	assert_dict(boats._trips).is_empty()
	assert_int(boats._returning[0].boats.size()).is_equal(1)


func test_a_right_click_boards_with_a_whaler_and_attacks_with_ctrl() -> void:
	var enemy: Ship = _state.add_ship(2, Vector2(200, 25), 0.0, ShipClass.FRIGATE)
	var frigate: Ship = _state.add_ship(1, Vector2(180, 0), 0.0, ShipClass.FRIGATE)
	var input: OrderInput = auto_free(
		(load("res://game/orders/order_input.tscn") as PackedScene).instantiate()
	)
	add_child(input)
	var orders: Array[Order] = []
	input.order_given.connect(func(order: Order) -> void: orders.append(order))
	input.set_selected([_ship.id, frigate.id])
	input.show_view(_simulation.view_for(1))
	input._fight(enemy.id, false)
	assert_array(orders.map(func(order: Order) -> StringName: return order.type)).is_equal(
		[BoardingSystem.BOARD, AttackSystem.ATTACK]
	)
	assert_array(orders[0].ship_ids).is_equal([_ship.id])
	input._fight(enemy.id, true)
	assert_str(orders[2].type).is_equal(AttackSystem.ATTACK)
	assert_array(orders[2].ship_ids).is_equal([_ship.id, frigate.id])


func test_the_pointer_tells_the_breed_and_level_of_a_whale_in_sight() -> void:
	var display: WhaleDisplay = _create_display()
	_whale.breed = WhaleBreed.SPERM
	_whale.level = 3
	display.show_view(_simulation.view_for(1))
	assert_str(_describe()).is_equal("Cachalot  ·  Niv. 3")
	assert_array(display.find_children("*", "Label3D", true, false)).is_empty()
	assert_int(display.node_for(_whale.id).breed).is_equal(WhaleBreed.SPERM)
	assert_bool(display.node_for(_whale.id).is_old).is_false()
	_whale.level = 4
	display.show_view(_simulation.view_for(1))
	assert_bool(display.node_for(_whale.id).is_old).is_true()
	assert_str(_describe()).is_equal("Cachalot  ·  Niv. 4\nDangereuse")
	assert_bool(display._dangers[_whale.id].visible).is_true()
	_ship.position = Vector2(220, -_state.balance.ship_vision - 20.0)
	display.show_view(_simulation.view_for(1))
	assert_dict(display._dangers).is_empty()
	assert_str(_describe()).is_empty()


## Ce que lit le joueur 1 en passant la souris sur la baleine.
func _describe() -> String:
	var view: PlayerView = _simulation.view_for(1)
	return SeaHover.describe_whale(view.whales[_whale.id], view.balance())


func test_a_right_click_hunts_the_whale_or_docks_at_the_port() -> void:
	var camera: Camera3D = auto_free(Camera3D.new())
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 100.0
	camera.make_current()
	var input: OrderInput = auto_free(
		(load("res://game/orders/order_input.tscn") as PackedScene).instantiate()
	)
	add_child(input)
	input.setup(SeaMap.open_sea())
	var orders: Array[Order] = []
	input.order_given.connect(func(order: Order) -> void: orders.append(order))
	input.set_selected([_ship.id])
	_look_at(camera, _whale.position)
	input.show_view(_simulation.view_for(1))
	_click(input)
	assert_str(orders[0].type).is_equal(WhalingSystem.HUNT)
	assert_int(orders[0].target_id).is_equal(_whale.id)
	# Dans un groupe, le baleinier la chasse et les autres la canonnent.
	var frigate: Ship = _state.add_ship(1, Vector2(200, 20))
	input.set_selected([_ship.id, frigate.id])
	input.show_view(_simulation.view_for(1))
	_click(input)
	assert_str(orders[1].type).is_equal(WhalingSystem.HUNT)
	assert_array(orders[1].ship_ids).is_equal([_ship.id])
	assert_str(orders[2].type).is_equal(AttackSystem.ATTACK)
	assert_array(orders[2].ship_ids).is_equal([frigate.id])
	assert_int(orders[2].target_id).is_equal(_whale.id)
	orders.resize(1)
	input.set_selected([_ship.id])
	_ship.hold = [Goods.WHALE_OIL]
	_look_at(camera, Vector2.ZERO)
	input.show_view(_simulation.view_for(1))
	_click(input)
	assert_str(orders[1].type).is_equal(ExchangeSystem.DOCK)
	assert_int(orders[1].target_id).is_equal(_state.ports_of(1)[0].id)
	# Un radeau n'a rien à échanger.
	_ship.is_raft = true
	input.show_view(_simulation.view_for(1))
	_click(input)
	assert_str(orders[2].type).is_equal(MovementSystem.MOVE)


func test_the_help_mark_tells_what_a_whaler_can_do() -> void:
	var help: ShipHelp = auto_free(ShipHelp.new())
	add_child(help)
	help.set_selected([_ship.id])
	help.show_view(_simulation.view_for(1))
	assert_str(help.tooltip_text).contains("baleine : la traquer").contains("votre port : échanger")


## Baleinières déjà parties vers la baleine.
func _create_hunt() -> WhaleboatDisplay:
	_ship.hunt_target_id = _whale.id
	assert_str(_simulation.submit(1, WhalingSystem.launch_order([_ship.id]))).is_empty()
	return _create_boats()


func _create_boats() -> WhaleboatDisplay:
	var fleet: FleetDisplay = auto_free(FleetDisplay.new())
	add_child(fleet)
	fleet.show_view(_simulation.view_for(1))
	var whales: WhaleDisplay = _create_display()
	whales.show_view(_simulation.view_for(1))
	var boats: WhaleboatDisplay = auto_free(WhaleboatDisplay.new())
	add_child(boats)
	boats.set_process(false)
	boats.setup(fleet, whales)
	boats.show_view(_simulation.view_for(1))
	return boats


func _create_display() -> WhaleDisplay:
	var display: WhaleDisplay = auto_free(WhaleDisplay.new())
	add_child(display)
	display.set_process(false)
	return display


func _play(display: WhaleDisplay, seconds: float) -> void:
	for _step: int in int(seconds * 20.0):
		display._process(0.05)


func _look_at(camera: Camera3D, point: Vector2) -> void:
	camera.position = MapSpace.to_scene(point) + Vector3(0, 60, 0.1)
	camera.look_at(MapSpace.to_scene(point), Vector3.FORWARD)


func _click(input: OrderInput) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	click.position = get_viewport().get_visible_rect().size / 2.0
	input._unhandled_input(click)


## Hauteur du corps, et son inclinaison en degrés.
func _bearing(node: WhaleNode) -> Vector3:
	var shown: Transform3D = node.pose(0, node.cycle)
	return Vector3(shown.origin.y, rad_to_deg(asin(clampf(shown.basis.x.y, -1.0, 1.0))), 0.0)


## Les moments de la nage, sinon tirés au hasard.
func _beats() -> Array[float]:
	var beats: Array[float] = []
	for index: int in 8:
		beats.append(TAU * index / 8.0)
	return beats


## Plongée d'une baleine : sa plus grande courbure, puis la plus grande hauteur de sa queue.
func _dive(breed: int, beat: float) -> Vector2:
	var node: WhaleNode = auto_free(WhaleNode.new())
	add_child(node)
	node.wear(breed)
	_whale.breed = breed
	node.show_whale(_whale, 0.0)
	node._beat = beat
	node.cycle = 7.0
	node._is_under = true
	var dive := Vector2(0.0, -INF)
	while node.cycle < 13.0:
		var before: PackedVector4Array = node.spine()
		node.advance(1.0 / 60.0, 0.0)
		var spine: PackedVector4Array = node.spine()
		for link: int in WhaleNode.LINKS:
			# Aucun point ne saute, et les vertèbres gardent leur longueur.
			assert_float(spine[link].distance_to(before[link])).is_less(0.15)
			if link > 0:
				var bone := Vector2(spine[link].x - spine[link - 1].x, spine[link].y - spine[link - 1].y)
				assert_float(bone.length()).is_equal_approx(WhaleNode.LINK, 0.001)
		dive.x = maxf(dive.x, spine[0].z - spine[WhaleNode.LINKS - 1].z)
		dive.y = maxf(dive.y, (node.pose(0, node.cycle) * Vector3(spine[0].x, spine[0].y, 0.0)).y)
	return dive


func _swim_until_it_blows(node: WhaleNode) -> void:
	node.show_whale(_whale, 0.0)
	node.hunter_id = 7  # Une baleine chassée ne saute pas.
	for _step: int in 400:
		if node._blow.is_blowing():
			return
		node.advance(1.0 / 60.0, 0.0)
	fail("Elle ne souffle pas")


## Étendue de la vapeur, par rapport à l'évent.
func _cloud(node: WhaleNode, vent: Vector3) -> AABB:
	var cloud := AABB()
	for puff: WhaleBlow.Puff in node._blow.puffs:
		cloud = cloud.expand(puff.place() - vent)
	return cloud
