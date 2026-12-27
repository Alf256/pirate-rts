extends GdUnitTestSuite
## Les touches des navires, et ce que l'écran montre avant et pendant un tir.

var _host: MatchHost
var _simulation: Simulation
var _scene: MatchScene
var _attacks: AttackInput
var _preview: ShotPreview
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
	_preview = _scene.get_node("ShotPreview")
	(_scene.get_node("Interface/Selection") as Selection)._select([1])


## Les canons tirent seuls : les anciennes touches de tir n'ont plus d'effet, ni de jauge.
func test_the_old_shot_keys_do_nothing() -> void:
	var orders: Array[Order] = []
	_attacks.order_given.connect(func(order: Order) -> void: orders.append(order))
	for code: Key in [KEY_E, KEY_F]:
		_key(code, true)
		_key(code, false)
	assert_array(orders).is_empty()
	_key(AttackInput.ABILITY_KEY, true)
	assert_int(orders.size()).is_equal(1)
	var gauges: Node = _scene.get_node("Interface/ControlBar/%AttackGauges")
	for side: String in ["Larboard", "Starboard", "Long"]:
		assert_bool(gauges.has_node(side)).is_false()


func test_the_chance_shows_before_the_shot() -> void:
	_place_enemy(Vector2(0, 15))
	await _wait(0.0)
	_point_at(Vector2(0, 15))
	await await_idle_frame()
	assert_str(_chance()).is_equal("50 % de toucher")
	_simulation._state.ships[1].level = 3
	_place_enemy(Vector2(0, 30))
	await _wait(0.0)
	_point_at(Vector2(0, 30))
	await await_idle_frame()
	assert_str(_chance()).is_equal("22 % de toucher")
	_place_enemy(Vector2(0, 50))
	await _wait(0.0)
	_point_at(Vector2(0, 50))
	await await_idle_frame()
	assert_str(_chance()).is_equal("Hors de portée")
	_point_at(Vector2(-60, -40))
	await await_idle_frame()
	assert_bool((_preview.get_node("Sign") as Node3D).visible).is_false()


## Sans pointer personne, la chance reste au-dessus du navire attaqué.
func test_the_chance_stays_above_the_attacked_ship() -> void:
	_place_enemy(Vector2(0, 15))
	_simulation.submit(1, AttackSystem.attack_order([1], 2))
	_point_at(Vector2(-60, -40))
	await _wait(0.0)
	assert_str(_chance()).is_equal("50 % de toucher")
	(_scene.get_node("Interface/Selection") as Selection)._select([])
	await _wait(0.0)
	assert_bool((_preview.get_node("Sign") as Node3D).visible).is_false()


## Celle d'aborder se lit avant l'ordre, seulement pour un navire qui peut aborder.
func test_the_boarding_chance_shows_before_the_order() -> void:
	_simulation._state.ships[1].ship_class = ShipClass.WHALER
	_simulation._state.ships[2].level = 2
	_place_enemy(Vector2(0, 50))
	await _wait(0.0)
	_point_at(Vector2(0, 50))
	await await_idle_frame()
	assert_str(_chance()).is_equal("Hors de portée\n25 % d'aborder, sous 50 % de coque")
	_simulation._state.ships[2].hull = 20.0
	await _wait(0.0)
	assert_str(_chance()).is_equal("Hors de portée\n25 % d'aborder")


## Un pirate peut aborder un navire, jamais une baleine : seule la chance de toucher se lit.
func test_the_chance_shows_above_a_whale() -> void:
	_simulation._state.players[1].faction = Faction.PIRATE
	_place_enemy(Vector2(-400, 0))
	var whale := Whale.new()
	whale.id = -1001
	whale.position = Vector2(0, 15)
	whale.home = whale.position
	whale.phase_left = 1000.0
	_simulation._state.whales[whale.id] = whale
	await _wait(0.0)
	_point_at(whale.position)
	await await_idle_frame()
	assert_str(_chance()).is_equal("17 % de toucher")
	_point_at(Vector2(-60, -40))
	await await_idle_frame()
	assert_bool((_preview.get_node("Sign") as Node3D).visible).is_false()
	assert_str(_simulation.submit(1, AttackSystem.attack_order([1], whale.id))).is_empty()
	await _wait(0.0)
	assert_str(_chance()).is_equal("17 % de toucher")
	whale.is_under = true
	await _wait(0.0)
	assert_bool((_preview.get_node("Sign") as Node3D).visible).is_false()


## Les deux arcs tournent avec le navire ; les autres classes gardent un cercle.
func test_a_whaler_shows_two_arcs_instead_of_a_circle() -> void:
	var good: float = _balance.gun_stats[GunType.SHORT].good_max
	await _wait(0.0)
	assert_object(_preview._ranges[1]).is_instanceof(RangeRing)
	_preview._ranges[1].free()
	_preview._ranges.clear()
	_simulation._state.ships[1].ship_class = ShipClass.WHALER
	await _wait(0.1)
	var arcs: ShotArcs = _preview._ranges[1]
	var node: ShipNode = (_scene.get_node("FleetDisplay") as FleetDisplay).node_for(1)
	assert_float(arcs.rotation.y).is_equal(node.rotation.y)
	# Rien devant ni derrière : le contour tient dans l'arc.
	var box: AABB = arcs.mesh.get_aabb()
	assert_float(box.end.z).is_equal_approx(good, 0.1)
	assert_float(box.end.x).is_less(good * 0.75)


func test_keys_do_nothing_without_a_ship_or_while_writing() -> void:
	var orders: Array[Order] = []
	_attacks.order_given.connect(func(order: Order) -> void: orders.append(order))
	var editor := LineEdit.new()
	_scene.get_node("Interface").add_child(editor)
	editor.grab_focus()
	_key(AttackInput.ABILITY_KEY, true)
	editor.release_focus()
	(_scene.get_node("Interface/Selection") as Selection)._select([])
	_key(AttackInput.ABILITY_KEY, true)
	assert_array(orders).is_empty()


func _place_enemy(place: Vector2) -> void:
	_simulation._state.ships[2].position = place


func _chance() -> String:
	assert_bool((_preview.get_node("Sign") as Node3D).visible).is_true()
	return (_preview.get_node("Sign/Chance") as Label3D).text


func _wait(seconds: float) -> void:
	_simulation.advance(seconds)
	_host._publish()
	await await_idle_frame()
	await await_idle_frame()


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
