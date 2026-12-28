extends GdUnitTestSuite
## Modèles et gestes des soldats, sans la partie autour.

const FACTIONS: Array[int] = [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]
const SIZE: int = 6
## Camp de chaque unité spéciale.
const SPECIALISTS: Dictionary[int, int] = {
	SoldiersWeapon.CANNON: Faction.FRENCH,
	SoldiersWeapon.PIKE: Faction.SPANISH,
	SoldiersWeapon.POWDER_BARREL: Faction.PIRATE,
}


func test_each_side_has_its_own_soldiers() -> void:
	var looks: Array[AABB] = []
	for faction: int in FACTIONS:
		var node: SoldiersNode = _unit(faction)
		assert_int(node.standing_count()).is_equal(Balance.new().soldiers_per_unit)
		assert_object((node._figures[0].mesh.material_override as ShaderMaterial).shader).is_same(
			FactionModels.PEOPLE["soldiers"]
		)
		var box: AABB = node._figures[0].mesh.mesh.get_aabb()
		assert_array(looks).not_contains([box])
		looks.append(box)


## Trois joueurs et leurs unités au complet, tous à l'écran.
func test_every_unit_of_a_match_together_stays_light() -> void:
	var triangles: int = 0
	for faction: int in FACTIONS:
		triangles += _triangles(_unit(faction)) * Balance.new().max_soldiers
	assert_int(triangles).is_less(360_000)


func test_each_special_unit_has_its_own_men() -> void:
	var balance := Balance.new()
	for weapon: int in SPECIALISTS:
		var ordinary: SoldiersNode = _unit(SPECIALISTS[weapon])
		var node: SoldiersNode = _special(weapon)
		assert_int(node.standing_count()).is_equal(balance.special_unit_sizes[weapon])
		assert_object(node._figures[0].mesh.mesh).is_not_same(ordinary._figures[0].mesh.mesh)
		assert_object((node._figures[0].mesh.material_override as ShaderMaterial).shader).is_same(
			FactionModels.PEOPLE["soldiers"]
		)
		assert_int(_triangles(node)).is_less_equal(_triangles(ordinary) * 6 / 5)


func test_special_units_walk_wait_attack_and_fall() -> void:
	for weapon: int in SPECIALISTS:
		var node: SoldiersNode = _special(weapon)
		assert_int(_value(node, 0, &"stance")).is_equal(SoldiersDisplay.STANCES[weapon])
		node.show_place(Vector3(4, 0, 0))
		_wait(node, 0.3)
		assert_float(_value(node, 0, &"walk")).is_greater(0.9)
		_wait(node, 4.0)
		assert_float(_value(node, 0, &"walk")).is_equal(0.0)
		node.fire(Vector2.DOWN)
		_wait(node, 0.7)
		if weapon == SoldiersWeapon.CANNON:
			# Seul le canon tire.
			assert_float(_value(node, 0, &"aim")).is_equal(0.0)
			assert_float(_value(node, 0, &"strike")).is_equal(0.0)
		else:
			assert_float(_value(node, 0, &"aim")).is_equal(1.0)
			assert_float(_value(node, 0, &"strike")).is_greater(0.5)
		node.show_count(node.standing_count() - 1)
		_wait(node, 1.0)
		assert_float(absf(_value(node, node.standing_count(), &"fall"))).is_equal(1.0)


func test_a_cannon_rolls_with_its_gunners_recoils_and_smokes() -> void:
	var node: SoldiersNode = _special(SoldiersWeapon.CANNON)
	var cannon: FieldCannon = node._cannon
	var barrel: Node3D = cannon._model
	node.show_place(Vector3(2, 0, 0))
	_wait(node, 4.0)
	# Une roue de rayon 1 tourne d'autant que le sol défile.
	assert_float(cannon._rolled).is_equal_approx(2.0 / ModelScale.SOLDIER, 0.1)
	assert_float(barrel.position.x).is_equal(0.0)
	node.fire(Vector2.RIGHT)
	await await_millis(700)
	assert_int(node.find_children("*", "CPUParticles3D", true, false).size()).is_equal(2)
	_wait(node, 0.2)
	assert_float(barrel.position.x).is_less(-0.5)
	# Il attend d'être rechargé avant de revenir en place.
	_wait(node, 2.0)
	assert_float(barrel.position.x).is_less(-0.5)
	_wait(node, CannonDrill.DONE - 2.0)
	assert_float(barrel.position.x).is_equal_approx(0.0, 0.01)


func test_an_abandoned_cannon_disappears_with_the_bodies() -> void:
	var node: SoldiersNode = _special(SoldiersWeapon.CANNON)
	node.show_count(1)
	_wait(node, 7.0)
	assert_float(node._cannon.position.y).is_equal(0.0)
	node.show_count(0)
	_wait(node, 2.0)
	assert_float(node._cannon.position.y).is_equal(0.0)
	_wait(node, 5.0)
	assert_float(node._cannon.position.y).is_equal_approx(-FieldCannon.HEIGHT, 0.01)


## À la distance de jeu, l'affichage prend une version bien plus légère de chaque homme.
func test_a_soldier_seen_from_afar_is_much_lighter() -> void:
	var units: Array[SoldiersNode] = []
	units.assign(FACTIONS.map(_unit))
	units.append_array(SPECIALISTS.keys().map(_special))
	for node: SoldiersNode in units:
		for figure: SoldiersNode.Figure in node._figures:
			var surface: Dictionary = RenderingServer.mesh_get_surface(figure.mesh.mesh.get_rid(), 0)
			var lightest: int = surface["index_data"].size()
			for lod: Dictionary in surface["lods"]:
				lightest = mini(lightest, lod["index_data"].size())
			assert_int(lightest).is_less(surface["index_data"].size() / 4)


func test_they_march_to_their_place_then_wait() -> void:
	var node: SoldiersNode = _unit(Faction.FRENCH)
	_wait(node, 0.5)
	assert_float(_value(node, 0, &"walk")).is_equal(0.0)
	node.show_place(Vector3(4, 0, 0))
	_wait(node, 0.3)
	assert_float(_value(node, 0, &"walk")).is_greater(0.9)
	_wait(node, 4.0)
	assert_float(node.position.x).is_equal_approx(4.0, 0.05)
	assert_float(_value(node, 0, &"walk")).is_equal(0.0)


func test_troops_march_in_step_and_buccaneers_do_not() -> void:
	for faction: int in FACTIONS:
		var node: SoldiersNode = _unit(faction)
		_wait(node, 0.2)
		var is_in_step: bool = is_equal_approx(_value(node, 0, &"stride"), _value(node, 1, &"stride"))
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


func _unit(
	faction: int, count: int = SIZE, weapon: int = SoldiersWeapon.of_faction(faction)[0]
) -> SoldiersNode:
	var scene: PackedScene = load("res://game/soldiers/soldiers_node.tscn")
	var node: SoldiersNode = auto_free(scene.instantiate())
	add_child(node)
	node.set_process(false)
	node.set_unit(faction, weapon)
	node.show_count(count, true)
	return node


func _special(weapon: int) -> SoldiersNode:
	var node: SoldiersNode = _unit(SPECIALISTS[weapon], SIZE, weapon)
	node.show_weapon(SoldiersDisplay.STANCES[weapon])
	return node


func _triangles(node: SoldiersNode) -> int:
	var corners: int = 0
	for figure: SoldiersNode.Figure in node._figures:
		corners += figure.mesh.mesh.get_faces().size()
	return corners / 3


func _wait(node: SoldiersNode, seconds: float) -> void:
	for step: int in roundi(seconds / 0.02):
		node._process(0.02)


func _value(node: SoldiersNode, index: int, parameter: StringName) -> Variant:
	return node._figures[index].mesh.get_instance_shader_parameter(parameter)
