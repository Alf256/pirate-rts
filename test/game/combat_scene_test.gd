extends GdUnitTestSuite
## Vérifie le combat du clic jusqu'à l'affichage.


func test_right_click_on_an_enemy_attacks_it() -> void:
	var ship: Ship = await _ship_after_click(Faction.FRENCH, Faction.PIRATE, false)
	assert_int(ship.attack_target_id).is_equal(2)


func test_pirate_right_click_boards_and_ctrl_attacks() -> void:
	var boarder: Ship = await _ship_after_click(Faction.PIRATE, Faction.FRENCH, false)
	assert_int(boarder.boarding_target_id).is_equal(2)
	assert_int(boarder.attack_target_id).is_equal(0)
	var attacker: Ship = await _ship_after_click(Faction.PIRATE, Faction.FRENCH, true)
	assert_int(attacker.boarding_target_id).is_equal(0)
	assert_int(attacker.attack_target_id).is_equal(2)


func test_effects_play_then_disappear() -> void:
	var display: CombatDisplay = auto_free(CombatDisplay.new())
	display.setup(func(_place: Vector2) -> float: return 0.0)
	add_child(display)
	var fired: MatchEvent = MatchEvent.create(
		BroadsideSystem.FIRED, {"ship_id": 1, "from": Vector2.ZERO, "flank": Vector2.DOWN, "count": 3}
	)
	var landing: Dictionary = {
		"target_id": 2, "position": Vector2(0, 20),
		"places": PackedVector2Array([Vector2(0, 20), Vector2(4, 26), Vector2(-5, 15)]),
		"hits": PackedByteArray([1, 0, 0]),
	}
	# Tireur caché : une gerbe ou des éclats par boulet, sans trajectoire.
	var hidden: MatchEvent = MatchEvent.create(BroadsideSystem.LANDED, landing)
	var seen: MatchEvent = MatchEvent.create(
		BroadsideSystem.LANDED, landing.merged({"from": Vector2.ZERO, "ship_id": 1, "chained": PackedByteArray([0, 1, 0])})
	)
	var sunk: MatchEvent = MatchEvent.create(
		SinkingSystem.SUNK,
		{"position": Vector2.ZERO, "heading": 0.0, "type": ShipType.BRIG, "faction": Faction.PIRATE,
			"ship_class": ShipClass.SMALL}
	)
	var port_fired: MatchEvent = MatchEvent.create(
		PortCannonSystem.FIRED, {"from": Vector2.ZERO, "to": Vector2(0, 30)}
	)
	for event: MatchEvent in [fired, hidden, seen, port_fired, sunk]:
		display.show_event(event)
	assert_int(display.get_child_count()).is_equal(7)
	# Un boulet par canon.
	assert_int((display.get_child(4) as BroadsideEffect)._balls.size()).is_equal(3)
	await await_millis(int(SinkingEffect.DURATION * 1000.0) + 500)
	assert_int(display.get_child_count()).is_equal(0)


func test_a_fort_fires_over_its_port() -> void:
	var from := Vector2(-12, 0)
	var sea := Vector2(26, 0)
	var display: CombatDisplay = auto_free(CombatDisplay.new())
	display.setup(func(_place: Vector2) -> float: return 1.0)
	add_child(display)
	var heights: Array[float] = []
	for building: int in [Building.NONE, Building.FORT]:
		display.show_event(MatchEvent.create(
			PortCannonSystem.FIRED, {"from": from, "to": sea, "building": building}
		))
		var volley: VolleyEffect = display.get_child(-1)
		volley._fly(0.25)
		heights.append((volley._balls[0] as Node3D).position.y)
	assert_float(heights[1]).is_greater(heights[0] + 1.5)


func test_points_rise_where_they_are_earned(
	type: StringName, words: String, _test_parameters := [
		[FoundingSystem.FOUNDED, "+50"],
		[TradingPostSystem.SHIPPED, "+50"],
		[VoyageSystem.EXPORTED, "+50"],
		[ExchangeSystem.SOLD, "+50"],
		[BoardingSystem.CAPTURED, "Abordé ! +50"],
	]
) -> void:
	var display: CombatDisplay = auto_free(CombatDisplay.new())
	display.setup(func(_place: Vector2) -> float: return 0.0)
	add_child(display)
	display.show_event(MatchEvent.create(type, {"position": Vector2(30, 12), "points": 50}))
	var effect: PointsEffect = display.get_child(0)
	assert_str(effect.text).is_equal(words)
	assert_vector(MapSpace.to_map(effect.position)).is_equal_approx(
		Vector2(30, 12), Vector2(0.1, 0.1)
	)


## Sélectionne le navire du joueur, clique sur l'ennemi et renvoie le navire.
func _ship_after_click(faction: int, enemy_faction: int, ctrl: bool) -> Ship:
	var balance := Balance.new()
	var host := MatchHost.new(Simulation.new(MatchConfig.create(
		[faction, enemy_faction], [Vector2.ZERO, Vector2(15, -42)], balance.target_score
	), balance))
	var client := LocalMatchClient.new(host, 1)
	var views: Array[PlayerView] = []
	client.view_received.connect(func(view: PlayerView) -> void: views.append(view))
	var scene: MatchScene = TestMatchScene.create()
	scene.setup(client, SeaMap.open_sea())
	var root := Node.new()
	for node: Node in [client, scene, host]:
		root.add_child(node)
	add_child(root)
	await await_millis(200)

	var fleet: FleetDisplay = scene.get_node("FleetDisplay")
	var viewport: Viewport = fleet.get_viewport()
	var camera: Camera3D = viewport.get_camera_3d()
	camera.size = 90.0  # Les deux navires tiennent à l'écran.
	for pressed: bool in [true, false]:
		var select := InputEventMouseButton.new()
		select.button_index = MOUSE_BUTTON_LEFT
		select.pressed = pressed
		select.position = camera.unproject_position(fleet.node_for(1).position)
		viewport.push_input(select, true)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	click.ctrl_pressed = ctrl
	# La voile, au-dessus de la mer : c'est là que le joueur clique.
	click.position = camera.unproject_position(fleet.node_for(2).position + Vector3.UP * 4.0)
	assert_bool(viewport.get_visible_rect().has_point(click.position)).is_true()
	viewport.push_input(click, true)
	await await_millis(300)
	var ship: Ship = views.back().ships[1]
	root.free()
	return ship


func test_a_ball_on_a_whale_raises_water_not_splinters() -> void:
	var display: CombatDisplay = auto_free(CombatDisplay.new())
	add_child(display)
	var hits := PackedByteArray([1, 0])
	for target_id: int in [2, -5]:
		display.show_event(MatchEvent.create(BroadsideSystem.LANDED, {
			"target_id": target_id, "position": Vector2(0, 20), "from": Vector2.ZERO, "ship_id": 1,
			"chained": PackedByteArray([0, 0]),
			"places": PackedVector2Array([Vector2(0, 20), Vector2(4, 28)]), "hits": hits,
		}))
	var ship_balls: Array = (display.get_child(0) as BroadsideEffect)._balls
	var whale_balls: Array = (display.get_child(1) as BroadsideEffect)._balls
	assert_bool(ship_balls[0].is_hit).is_true()
	assert_bool(whale_balls[0].is_hit).is_false()
	assert_int(hits[0]).is_equal(1)


## Des planches ne volent que d'un navire.
func test_a_port_ball_throws_earth_ashore_and_wood_from_a_ship() -> void:
	for ground: float in [2.0, -1.0]:
		var display: CombatDisplay = auto_free(CombatDisplay.new())
		add_child(display)
		display.setup(func(_place: Vector2) -> float: return ground)
		display.show_event(MatchEvent.create(
			PortCannonSystem.FIRED, {"from": Vector2.ZERO, "to": Vector2(0, 30)}
		))
		var volley: VolleyEffect = display.get_child(0)
		volley._hit()
		var has_earth: bool = false
		for child: Node in volley.get_children():
			has_earth = has_earth or child is EarthBurst
		assert_bool(has_earth).is_equal(ground > 0.0)
