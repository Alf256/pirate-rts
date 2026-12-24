extends GdUnitTestSuite
## Vérifie le combat du clic jusqu'à l'affichage.


func test_right_click_on_an_enemy_attacks_it() -> void:
	var runner: GdUnitSceneRunner = scene_runner("res://game/main.tscn")
	await runner.simulate_frames(5)
	var views: Array[PlayerView] = []
	for child: Node in runner.scene().get_children():
		if child is MatchClient:
			(child as MatchClient).view_received.connect(
				func(view: PlayerView) -> void: views.append(view)
			)
	var fleet: FleetDisplay = runner.find_child("FleetDisplay", true, false)
	var enemy: ShipNode = fleet.node_for(2)
	var viewport: Viewport = enemy.get_viewport()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	# La voile, au-dessus de la mer : c'est là que le joueur clique.
	click.position = viewport.get_camera_3d().unproject_position(
		enemy.position + Vector3.UP * 4.0
	)
	assert_bool(viewport.get_visible_rect().has_point(click.position)).is_true()
	viewport.push_input(click, true)
	await await_millis(300)
	assert_int(views.back().ships[1].attack_target_id).is_equal(2)


func test_effects_play_then_disappear() -> void:
	var display: CombatDisplay = auto_free(CombatDisplay.new())
	add_child(display)
	var fired: MatchEvent = MatchEvent.create(
		BroadsideSystem.FIRED, {"from": Vector2.ZERO, "to": Vector2(0, 30)}
	)
	var sunk: MatchEvent = MatchEvent.create(
		SinkingSystem.SUNK,
		{"position": Vector2.ZERO, "heading": 0.0, "faction": Faction.PIRATE}
	)
	display.show_event(fired)
	display.show_event(sunk)
	assert_int(display.get_child_count()).is_equal(2)
	await await_millis(int(SinkingEffect.DURATION * 1000.0) + 500)
	assert_int(display.get_child_count()).is_equal(0)
