extends GdUnitTestSuite
## Ce que le joueur voit du vent.


func after_test() -> void:
	StormWind.blow([])
	StormWind.set_sea_way(Vector2.ZERO)


func test_the_rose_shows_the_way_and_the_time_left() -> void:
	var simulation := Simulation.new(MatchConfig.create([Faction.FRENCH], [Vector2.ZERO], 1000))
	var rose: WindRose = auto_free((load("res://game/wind/wind_rose.tscn") as PackedScene).instantiate())
	add_child(rose)
	simulation._state.wind.time_left = 41.5
	for heading: float in [0.0, 1.0, PI, 5.0]:
		simulation._state.wind.heading = heading
		rose.show_view(simulation.view_for(1))
		var expected: Vector2 = MatchCamera.screen_at(0.0) * Vector2.from_angle(heading)
		assert_float(rose.arrow().dot(expected.normalized())).is_equal_approx(1.0, 0.001)
		rose.show_turn(MatchCamera.screen_at(2.0))
		expected = MatchCamera.screen_at(2.0) * Vector2.from_angle(heading)
		assert_float(rose.arrow().dot(expected.normalized())).is_equal_approx(1.0, 0.001)
		rose.show_turn(MatchCamera.screen_at(0.0))
	assert_str((rose.get_node("%WindTime") as Label).text).is_equal("42 s")
	assert_str(rose.tooltip_text).contains("25 % plus vite")


func test_a_storm_wins_over_the_sea_wind() -> void:
	StormWind.set_sea_way(Vector2.RIGHT)
	var gale := StormWind.Gale.new()
	gale.zone = Vector4(0, 0, 100, 1)
	gale.way = Vector2.DOWN
	StormWind.blow([gale])
	assert_vector(StormWind.way_at(Vector2.ZERO)).is_equal(Vector2.DOWN)
	assert_vector(StormWind.way_at(Vector2(300, 0))).is_equal(Vector2.RIGHT)


func test_smoke_drifts_with_the_wind() -> void:
	for path: String in [
		"res://game/ports/chimney_smoke.tscn", "res://game/combat/smoke_burst.tscn",
		"res://game/soldiers/musket_smoke.tscn",
	]:
		var smoke: WindSmoke = auto_free((load(path) as PackedScene).instantiate())
		add_child(smoke)
		smoke.rotation.y = 1.2
		StormWind.set_sea_way(Vector2.UP)
		smoke._process(0.0)
		var drift: Vector3 = smoke.gravity
		if smoke.local_coords:
			drift = smoke.global_basis * drift
		assert_vector(MapSpace.to_map(drift).normalized()).is_equal_approx(Vector2.UP, Vector2.ONE * 0.01)
