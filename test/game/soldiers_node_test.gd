extends GdUnitTestSuite
## Modèles et gestes des soldats, sans la partie autour.

const FACTIONS: Array[int] = [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]
const SIZE: int = 6


func test_each_side_has_its_own_soldiers() -> void:
	var looks: Array[AABB] = []
	for faction: int in FACTIONS:
		var node: SoldiersNode = _unit(faction)
		assert_int(node.standing_count()).is_equal(Balance.new().soldiers_per_unit)
		assert_object(node._figures[0].mesh.material_override).is_same(
			FactionModels.MATERIALS["soldiers"]
		)
		var box: AABB = node._figures[0].mesh.mesh.get_aabb()
		assert_array(looks).not_contains([box])
		looks.append(box)


## Trois joueurs et leurs unités au complet, tous à l'écran.
func test_every_unit_of_a_match_together_stays_light() -> void:
	var balance := Balance.new()
	var triangles: int = 0
	for faction: int in FACTIONS:
		for figure: SoldiersNode.Figure in _unit(faction)._figures:
			triangles += figure.mesh.mesh.get_faces().size() / 3 * balance.max_soldiers
	assert_int(triangles).is_less(360_000)


## À la distance de jeu, l'affichage prend une version bien plus légère de chaque homme.
func test_a_soldier_seen_from_afar_is_much_lighter() -> void:
	for faction: int in FACTIONS:
		for figure: SoldiersNode.Figure in _unit(faction)._figures:
			var surface: Dictionary = RenderingServer.mesh_get_surface(figure.mesh.mesh.get_rid(), 0)
			var lightest: int = surface["index_data"].size()
			for lod: Dictionary in surface["lods"]:
				lightest = mini(lightest, lod["index_data"].size())
			assert_int(lightest).is_less(surface["index_data"].size() / 4)


func test_they_march_to_their_place_then_wait() -> void:
	var node: SoldiersNode = _unit(Faction.FRENCH)
	_wait(node, 0.5)
	var resting: float = _value(node, 0, &"phase")
	assert_float(_value(node, 0, &"walk")).is_equal(0.0)
	node.show_place(Vector3(4, 0, 0))
	_wait(node, 0.3)
	assert_float(_value(node, 0, &"walk")).is_equal_approx(1.0, 0.01)
	_wait(node, 4.0)
	assert_float(node.position.x).is_equal_approx(4.0, 0.05)
	assert_float(_value(node, 0, &"walk")).is_equal(0.0)
	# À l'arrêt, le geste d'attente continue.
	assert_float(_value(node, 0, &"phase")).is_greater(resting)


func test_troops_march_in_step_and_buccaneers_do_not() -> void:
	for faction: int in FACTIONS:
		var node: SoldiersNode = _unit(faction)
		_wait(node, 0.2)
		var is_in_step: bool = is_equal_approx(_value(node, 0, &"phase"), _value(node, 1, &"phase"))
		assert_bool(is_in_step).is_equal(faction != Faction.PIRATE)


func test_they_turn_aim_fire_and_lower_their_weapon() -> void:
	var node: SoldiersNode = _unit(Faction.SPANISH)
	node.fire(Vector2.DOWN)
	_wait(node, 0.4)
	assert_float(_value(node, 0, &"aim")).is_equal(1.0)
	assert_float(_value(node, 0, &"strike")).is_equal(0.0)
	_wait(node, 0.12)
	assert_float(_value(node, 0, &"strike")).is_greater(0.5)
	_wait(node, 1.5)
	assert_float(_value(node, 0, &"aim")).is_equal(0.0)
	assert_float(_value(node, 0, &"strike")).is_equal(0.0)
	var front: Vector3 = (node.get_node("Figures") as Node3D).global_basis.x.normalized()
	assert_float(front.dot(MapSpace.to_scene(Vector2.DOWN))).is_greater(0.95)


func test_only_guns_make_smoke() -> void:
	for weapon: SoldiersNode.Weapon in SoldiersNode.Weapon.values():
		var node: SoldiersNode = _unit(Faction.FRENCH)
		node.show_weapon(weapon)
		assert_int(_value(node, SIZE - 1, &"stance")).is_equal(weapon)
		node.fire(Vector2.RIGHT)
		await await_millis(700)
		var bursts: Array[Node] = node.find_children("*", "CPUParticles3D", true, false)
		assert_bool(bursts.is_empty()).is_equal(weapon != SoldiersNode.Weapon.GUN)


func test_a_lost_soldier_falls_where_he_stood_and_a_new_one_takes_his_place() -> void:
	var node: SoldiersNode = _unit(Faction.PIRATE)
	var lost: MeshInstance3D = node._figures[SIZE - 1].mesh
	var place: Vector3 = lost.global_position
	node.show_count(SIZE - 1)
	node.show_place(Vector3(10, 0, 0))
	_wait(node, 2.0)
	assert_int(node.standing_count()).is_equal(SIZE - 1)
	assert_float(absf(_value(node, SIZE - 1, &"fall"))).is_equal(1.0)
	assert_float(lost.global_position.distance_to(place)).is_less(0.01)
	assert_bool(lost.visible).is_true()
	_wait(node, 6.0)
	assert_bool(lost.visible).is_false()
	node.show_count(SIZE)
	_wait(node, 0.1)
	assert_bool(lost.visible).is_true()
	assert_float(_value(node, SIZE - 1, &"fall")).is_equal(0.0)
	assert_float(lost.global_position.distance_to(node.position)).is_less(2.0)


## Une unité déjà réduite apparaît sans que personne ne tombe sous nos yeux.
func test_a_reduced_unit_appears_without_bodies() -> void:
	var node: SoldiersNode = _unit(Faction.FRENCH, 2)
	_wait(node, 0.1)
	var seen: Array = node._figures.filter(
		func(figure: SoldiersNode.Figure) -> bool: return figure.mesh.visible
	)
	assert_int(seen.size()).is_equal(2)


func _unit(faction: int, count: int = SIZE) -> SoldiersNode:
	var scene: PackedScene = load("res://game/soldiers/soldiers_node.tscn")
	var node: SoldiersNode = auto_free(scene.instantiate())
	add_child(node)
	node.set_process(false)
	node.set_faction(faction)
	node.show_count(count, true)
	return node


func _wait(node: SoldiersNode, seconds: float) -> void:
	for step: int in roundi(seconds / 0.02):
		node._process(0.02)


func _value(node: SoldiersNode, index: int, parameter: StringName) -> Variant:
	return node._figures[index].mesh.get_instance_shader_parameter(parameter)
