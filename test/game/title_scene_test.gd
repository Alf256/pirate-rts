extends GdUnitTestSuite
## Décor de l'écran de lancement, puis les boutons posés dessus.

var _scene: TitleScene
var _screen: SubViewport


func before_test() -> void:
	_screen = auto_free(SubViewport.new())
	_screen.size = Vector2i(1280, 720)
	add_child(_screen)
	_scene = (load("res://game/title/title_scene.tscn") as PackedScene).instantiate()
	_screen.add_child(_scene)


func test_the_ship_sails_and_the_camera_follows_it(
	size: Vector2i, _test_parameters := [
		[Vector2i(1280, 720)], [Vector2i(1280, 800)], [Vector2i(2560, 1080)],
	]
) -> void:
	_screen.size = size
	var hero: TitleShip = _scene.get_node(^"Hero")
	var camera: Camera3D = _scene.get_node(^"Camera")
	var start: Vector3 = hero.position
	var farthest: float = 0.0
	# Après l'arrivée de la caméra, tout le tour de l'île.
	for _moment: int in 13:
		_advance(20.0)
		farthest = maxf(farthest, hero.position.distance_to(start))
		var on_screen: Vector2 = camera.unproject_position(hero.position + Vector3.UP * 4.0)
		assert_bool(camera.is_position_behind(hero.position)).is_false()
		# Au milieu du dessin, et entier.
		assert_float(on_screen.x / size.x).is_between(0.35, 0.65)
		assert_float(on_screen.y / size.y).is_between(0.3, 0.9)
	assert_float(farthest).is_greater(TitleScene.HERO_RADIUS * 1.9)


func test_no_ship_ever_touches_the_island_or_another_ship() -> void:
	var map: SeaMap = TitleScene._island()
	var ships: Array[TitleShip] = [
		_scene.get_node(^"Hero"), _scene.get_node(^"Merchant"), _scene.get_node(^"Escort"),
	]
	for _step: int in 400:
		_advance(1.0)
		for ship: TitleShip in ships:
			var place: Vector2 = MapSpace.to_map(ship.position)
			assert_bool(map.is_land(place)).is_false()
			assert_float(map.closest_coast_point(place).distance_to(place)).is_greater(6.0)
		assert_float(ships[0].position.distance_to(ships[1].position)).is_greater(14.0)
		assert_float(ships[0].position.distance_to(ships[2].position)).is_greater(14.0)
		assert_bool(map.is_land(MapSpace.to_map(_camera_position()))).is_false()
		assert_float(_camera_position().distance_to(ships[2].position)).is_greater(14.0)


func test_a_pirate_town_stands_by_the_water() -> void:
	var port: PortNode = _scene.get_node(^"Port")
	assert_int(port.building_count()).is_equal(TitleScene.HOUSES.size())


func test_the_limits_of_a_match_are_hidden() -> void:
	assert_bool((_scene.get_node(^"MapDisplay/Outside") as Node3D).visible).is_false()
	assert_bool((_scene.get_node(^"MapDisplay/Europe") as Node3D).visible).is_false()


func test_the_buttons_answer_during_the_fades() -> void:
	var home: HomeScreen = auto_free(
		(load("res://ui/home_screen.tscn") as PackedScene).instantiate()
	)
	add_child(home)
	monitor_signals(home, false)
	(home.get_node(^"%HostButton") as Button).pressed.emit()
	await assert_signal(home).is_emitted("host_requested")
	(home.get_node(^"%Address") as LineEdit).text = " 100.64.0.1 "
	(home.get_node(^"%JoinButton") as Button).pressed.emit()
	await assert_signal(home).is_emitted("join_requested", ["100.64.0.1"])
	(home.get_node(^"%QuitButton") as Button).pressed.emit()
	await assert_signal(home).is_emitted("quit_requested")


func test_the_menu_ends_up_fully_visible() -> void:
	var home: HomeScreen = auto_free(
		(load("res://ui/home_screen.tscn") as PackedScene).instantiate()
	)
	add_child(home)
	Engine.time_scale = 10.0
	# En temps de jeu : dix fois moins en réel.
	await await_millis(4000)
	Engine.time_scale = 1.0
	assert_float((home.get_node(^"%Veil") as Control).modulate.a).is_equal_approx(0.0, 0.01)
	assert_float((home.get_node(^"%Heading") as Control).modulate.a).is_equal_approx(1.0, 0.01)
	assert_float((home.get_node(^"%Menu") as Control).modulate.a).is_equal_approx(1.0, 0.01)


func _camera_position() -> Vector3:
	return (_scene.get_node(^"Camera") as Camera3D).position


func _advance(seconds: float) -> void:
	for ship: Node in [_scene.get_node(^"Hero"), _scene.get_node(^"Merchant"), _scene.get_node(^"Escort")]:
		ship._process(seconds)
	_scene._process(seconds)
