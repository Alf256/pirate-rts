extends GdUnitTestSuite
## Les soldats et les canonniers rechargent entre deux tirs.

const STEP: float = 1.0 / 30.0

var _balance := Balance.new()


func test_every_gun_is_loaded_before_the_next_shot() -> void:
	for faction: int in [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]:
		for weapon: int in [SoldiersWeapon.MUSKET, SoldiersWeapon.ARQUEBUS, SoldiersWeapon.LONG_RIFLE]:
			var node: SoldiersNode = _unit(faction, weapon, SoldiersNode.Weapon.GUN)
			var time: float = _balance.soldiers_reload_time * _balance.weapon_effects[weapon].get(&"reload", 1.0)
			node.fire(Vector2.RIGHT, time)
			_wait(node, time * 0.6)
			assert_float(_least(node, &"loading")).is_equal(1.0)
			_wait(node, time * 0.4 - STEP)
			assert_float(_most(node, &"loading")).is_equal(0.0)
			assert_float(_least(node, &"stage")).is_greater(0.9)


func test_leaving_interrupts_it_without_a_jump() -> void:
	var node: SoldiersNode = _unit(Faction.FRENCH, SoldiersWeapon.MUSKET, SoldiersNode.Weapon.GUN)
	node.fire(Vector2.RIGHT, 4.0)
	_wait(node, 2.5)
	var before: float = _most(node, &"loading")
	assert_float(before).is_equal(1.0)
	for step: int in 30:
		node.show_place(node.position + Vector3(1.0, 0.0, 0.0))
		node._process(STEP)
		var now: float = _most(node, &"loading")
		assert_float(before - now).is_less(0.25)
		before = now
	assert_float(before).is_equal(0.0)


func test_one_falls_and_the_others_go_on() -> void:
	var node: SoldiersNode = _unit(Faction.FRENCH, SoldiersWeapon.MUSKET, SoldiersNode.Weapon.GUN)
	node.fire(Vector2.RIGHT, 4.0)
	_wait(node, 2.0)
	node.show_count(5)
	_wait(node, 0.5)
	assert_float(node._figures[5].loading).is_equal(0.0)
	assert_float(node._figures[0].loading).is_equal(1.0)


func test_blades_and_grenades_have_nothing_to_load() -> void:
	for weapon: SoldiersNode.Weapon in [SoldiersNode.Weapon.BLADE, SoldiersNode.Weapon.GRENADE]:
		var node: SoldiersNode = _unit(Faction.FRENCH, SoldiersWeapon.SWORD, weapon)
		node.fire(Vector2.RIGHT, 4.0)
		for step: int in 100:
			node._process(STEP)
			assert_float(_most(node, &"loading")).is_equal(0.0)


func test_the_gunners_serve_their_cannon_then_come_back() -> void:
	var node: SoldiersNode = _unit(Faction.FRENCH, SoldiersWeapon.CANNON, SoldiersNode.Weapon.BLADE)
	var time: float = _balance.soldiers_reload_time * _balance.weapon_effects[SoldiersWeapon.CANNON][&"reload"]
	node.fire(Vector2.RIGHT, time)
	_wait(node, SoldiersNode.SHOT)
	# Le coup part sur l'horloge de la scène, que ce test n'attend pas.
	node._cannon.fire()
	_wait(node, 3.0)
	# L'écouvillon est devant la bouche du canon, resté en arrière.
	assert_float(node._figures[CannonDrill.SPONGER].place.x).is_greater(FieldCannon.MUZZLE.x)
	assert_float(node._cannon._model.position.x).is_equal_approx(-FieldCannon.RECOIL, 0.01)
	_wait(node, time - SoldiersNode.SHOT - 3.0)
	assert_float(node._cannon._model.position.x).is_equal_approx(0.0, 0.01)
	for figure: SoldiersNode.Figure in node._figures:
		assert_vector(figure.mesh.position).is_equal_approx(figure.home, Vector3.ONE * 0.02)
		assert_float(figure.loading).is_equal(0.0)


func test_gunners_who_leave_drop_everything() -> void:
	var node: SoldiersNode = _unit(Faction.FRENCH, SoldiersWeapon.CANNON, SoldiersNode.Weapon.BLADE)
	node.fire(Vector2.RIGHT, 8.0)
	_wait(node, SoldiersNode.SHOT)
	node._cannon.fire()
	_wait(node, 3.0)
	assert_float(node._cannon._model.position.x).is_less(-0.5)
	for step: int in 60:
		node.show_place(node.position + Vector3(0.6, 0.0, 0.0))
		node._process(STEP)
	for figure: SoldiersNode.Figure in node._figures:
		assert_vector(figure.mesh.position).is_equal_approx(figure.home, Vector3.ONE * 0.02)
		assert_float(figure.loading).is_equal(0.0)
	assert_float(node._cannon._model.position.x).is_equal_approx(0.0, 0.01)


func _unit(faction: int, weapon: int, held: SoldiersNode.Weapon) -> SoldiersNode:
	var node: SoldiersNode = auto_free(SoldiersDisplay.SOLDIERS_SCENE.instantiate())
	add_child(node)
	node.set_process(false)
	node.set_unit(faction, weapon)
	node.show_weapon(held)
	node.show_place(node.position)
	return node


func _wait(node: SoldiersNode, seconds: float) -> void:
	for step: int in roundi(seconds / STEP):
		node._process(STEP)


func _values(node: SoldiersNode, parameter: StringName) -> Array:
	return node._figures.map(func(figure: SoldiersNode.Figure) -> float:
		return figure.mesh.get_instance_shader_parameter(parameter)
	)


func _least(node: SoldiersNode, parameter: StringName) -> float:
	return _values(node, parameter).min()


func _most(node: SoldiersNode, parameter: StringName) -> float:
	return _values(node, parameter).max()
