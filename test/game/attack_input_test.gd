extends GdUnitTestSuite
## Les deux attaques, des touches jusqu'à l'hôte et à l'affichage.

var _host: MatchHost
var _simulation: Simulation
var _scene: MatchScene
var _attacks: AttackInput
var _balance := Balance.new()


func before_test() -> void:
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.PIRATE], [Vector2.ZERO, Vector2(0, 60)], 1000
	))
	_host = MatchHost.new(_simulation)
	var client := LocalMatchClient.new(_host, 1)
	_scene = (load("res://game/match_scene.tscn") as PackedScene).instantiate()
	_scene.setup(client, SeaMap.open_sea())
	var root: Node = auto_free(Node.new())
	for node: Node in [client, _scene, _host]:
		root.add_child(node)
	add_child(root)
	await await_millis(100)
	# Le temps n'avance que quand le test le demande.
	_host.set_physics_process(false)
	(_scene.get_node("MatchCamera") as Camera3D).size = 90.0
	_attacks = _scene.get_node("AttackInput")
	(_scene.get_node("Interface/Selection") as Selection)._select([1])


func test_holding_then_releasing_fires_at_the_charged_distance() -> void:
	_point_at(Vector2(20, 0))
	_key(AttackInput.LONG_KEY, true)
	await _wait(0.0)
	assert_float(_attacks.aim_length(1)).is_equal_approx(_balance.long_shot_min_range, 1.0)
	await _wait(_balance.long_shot_charge_time / 2.0)
	var middle: float = (
		_balance.long_shot_min_range + _balance.long_shot_max_range_of(
			_simulation._state.ships[1]
		)
	) / 2.0
	assert_float(_attacks.aim_length(1)).is_equal_approx(middle, 1.0)
	assert_str(_gauge("Long")).is_equal("Charge 50 %")
	# La caméra a pu glisser : la souris est au bord de la fenêtre de test.
	_point_at(Vector2(20, 0))
	_key(AttackInput.LONG_KEY, false)
	assert_bool(_attacks.is_aiming()).is_false()
	var shot: LongShot = _simulation._state.shots.values()[0]
	assert_float(shot.remaining).is_equal_approx(middle, 1.0)
	assert_vector(shot.direction).is_equal_approx(Vector2.RIGHT, Vector2.ONE * 0.05)
	await _wait(0.2)
	assert_str(_gauge("Long")).is_equal("Tir long (F)  5 s")
	assert_int(_scene.get_node("LongShotDisplay").get_child_count()).is_equal(1)


func test_the_wide_shot_leaves_from_the_side_of_the_pointer() -> void:
	_point_at(Vector2(5, 20))
	_key(AttackInput.WIDE_KEY, true)
	await _wait(0.2)
	assert_str(_gauge("Starboard")).is_equal("Tribord (E)  6 s")
	assert_str(_gauge("Larboard")).is_equal("Bâbord (E)")


## Les deux arcs tournent avec le navire ; les autres classes gardent un cercle.
func test_a_whaler_shows_two_arcs_instead_of_a_circle() -> void:
	await _wait(0.0)
	_attacks._show_ranges()
	assert_object(_attacks._ranges[1]).is_instanceof(RangeRing)
	_attacks._ranges[1].free()
	_attacks._ranges.clear()
	_simulation._state.ships[1].ship_class = ShipClass.WHALER
	await _wait(0.1)
	_attacks._show_ranges()
	var arcs: ShotArcs = _attacks._ranges[1]
	var node: ShipNode = (_scene.get_node("FleetDisplay") as FleetDisplay).node_for(1)
	assert_float(arcs.rotation.y).is_equal(node.rotation.y)
	# Rien devant ni derrière : le contour tient dans l'arc.
	var box: AABB = arcs.mesh.get_aabb()
	assert_float(box.end.z).is_equal_approx(_balance.wide_shot_range, 0.1)
	assert_float(box.end.x).is_less(_balance.wide_shot_range * 0.75)


func test_keys_do_nothing_without_a_ship_or_while_writing() -> void:
	var editor := LineEdit.new()
	_scene.get_node("Interface").add_child(editor)
	editor.grab_focus()
	_key(AttackInput.LONG_KEY, true)
	assert_bool(_attacks.is_aiming()).is_false()
	editor.release_focus()
	(_scene.get_node("Interface/Selection") as Selection)._select([])
	_key(AttackInput.LONG_KEY, true)
	assert_bool(_attacks.is_aiming()).is_false()


func test_leaving_the_window_gives_up_the_shot() -> void:
	_point_at(Vector2(20, 0))
	_key(AttackInput.LONG_KEY, true)
	assert_bool(_simulation._state.ships[1].is_charging()).is_true()
	_attacks.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	assert_bool(_simulation._state.ships[1].is_charging()).is_false()
	assert_dict(_simulation._state.shots).is_empty()


func _wait(seconds: float) -> void:
	_simulation.advance(seconds)
	_host._publish()
	await await_idle_frame()
	await await_idle_frame()


func _gauge(side: String) -> String:
	return (_scene.get_node("Interface/ControlBar/%AttackGauges").get_node(side + "/Label") as Label).text


func _point_at(place: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = _scene.get_viewport().get_camera_3d().unproject_position(
		MapSpace.to_scene(place)
	)
	_scene.get_viewport().push_input(motion, true)


func _key(code: Key, pressed: bool) -> void:
	var key := InputEventKey.new()
	key.physical_keycode = code
	key.keycode = code
	key.unicode = code if pressed else 0
	key.pressed = pressed
	_scene.get_viewport().push_input(key, true)
