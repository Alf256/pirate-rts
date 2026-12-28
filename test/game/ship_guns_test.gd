extends GdUnitTestSuite
## Canons montrés sur les navires, et ce qu'on voit quand ils tirent.

const SCENE: PackedScene = preload("res://game/ships/ship_node.tscn")

var _balance := Balance.new()


## Chaque navire a une place pour tous les canons d'un bord.
func test_every_ship_shows_the_guns_it_carries_and_no_others() -> void:
	for ship_class: int in [ShipClass.NONE, ShipClass.SMALL] + ShipClass.CHOICES:
		for type: int in [ShipType.FRIGATE, ShipType.GALLEON, ShipType.BRIG]:
			var ship: Ship = _ship(type, ship_class)
			var node: ShipNode = _node(ship)
			var count: int = _side_count(ship)
			for flank: Vector2 in [ship.larboard(), -ship.larboard()]:
				var muzzles: PackedVector3Array = node.muzzles(flank, count)
				assert_int(muzzles.size()).is_equal(count)
				for muzzle: Vector3 in muzzles:
					assert_float(MapSpace.to_map(muzzle).dot(flank)).is_greater(0.0)
					assert_float(muzzle.y).is_greater(0.0)
			assert_int(_drawn(node)).is_equal(count * 2)
			node.show_guns({})
			assert_int(_drawn(node)).is_equal(0)
			assert_int(node.muzzles(ship.larboard(), 5).size()).is_equal(0)


func test_a_long_gun_has_a_longer_barrel() -> void:
	var ship: Ship = _ship(ShipType.FRIGATE, ShipClass.FRIGATE)
	ship.guns = {GunType.HEAVY_CANNON: 2}
	var node: ShipNode = _node(ship)
	var short_mouth: Vector3 = node.muzzles(ship.larboard(), 1)[0]
	node.show_guns({GunType.GREAT_CULVERIN: 1})
	var long_mouth: Vector3 = node.muzzles(ship.larboard(), 1)[0]
	assert_float(MapSpace.to_map(long_mouth - short_mouth).dot(ship.larboard())).is_greater(0.05)


func test_a_gun_recoils_smokes_and_comes_back() -> void:
	var ship: Ship = _ship(ShipType.FRIGATE, ShipClass.FRIGATE)
	var node: ShipNode = _node(ship)
	node.show_broadside(ship.larboard(), 4)
	var guns: ShipGuns = node._guns
	guns._process(ShipGuns.KICK)
	var backs: Array[bool] = []
	for mount: ShipGuns.Mount in guns._shown(true):
		backs.append(not mount.pose().is_equal_approx(mount.place))
	assert_int(backs.count(true)).is_between(1, 4)
	assert_int(guns.find_children("*", "CPUParticles3D", true, false).size()).is_equal(1)
	guns._process(ShipGuns.RETURN + 1.0)
	guns._process(0.1)
	assert_bool(guns.is_processing()).is_false()
	assert_int(node.crew().duty()).is_equal(ShipCrew.Duty.FIGHT)
	assert_bool(node.crew().is_larboard()).is_true()


## Chaque boulet part d'une bouche différente ; le chaîné n'a pas la même forme.
func test_each_ball_leaves_its_own_muzzle() -> void:
	var ship: Ship = _ship(ShipType.FRIGATE, ShipClass.FRIGATE)
	var node: ShipNode = _node(ship)
	var display: CombatDisplay = auto_free(CombatDisplay.new())
	display.setup(Callable(), Callable(), func(
		_id: int, side: Vector2, count: int
	) -> PackedVector3Array: return node.muzzles(side, count))
	add_child(display)
	var aim: Vector2 = ship.larboard()
	var target: Vector2 = aim * 20.0
	display.show_event(MatchEvent.create(BroadsideSystem.LANDED, {
		"target_id": 2, "ship_id": 1, "from": Vector2.ZERO, "position": target,
		"places": PackedVector2Array([target, target + Vector2(8, 0), target]),
		"hits": PackedByteArray([1, 0, 1]), "chained": PackedByteArray([0, 0, 1]),
	}))
	var balls: Array = (display.get_child(0) as BroadsideEffect)._balls
	var muzzles: PackedVector3Array = node.muzzles(aim, 3)
	for index: int in 3:
		assert_vector((balls[index] as BroadsideEffect.Ball).from).is_equal(muzzles[index])
	assert_object(balls[0].node.mesh).is_same(balls[1].node.mesh)
	assert_object(balls[0].node.mesh).is_not_same(balls[2].node.mesh)
	# Touché, il s'arrête sur la coque ; manqué, il finit dans l'eau.
	assert_float(balls[0].to.y).is_greater(0.0)
	assert_float(balls[1].to.y).is_equal(0.0)


func _ship(type: int, ship_class: int) -> Ship:
	var ship := Ship.new()
	ship.id = 1
	ship.type = type
	ship.ship_class = ship_class
	ship.guns = _balance.standard_guns(ship, Faction.FRENCH)
	return ship


func _node(ship: Ship) -> ShipNode:
	var node: ShipNode = auto_free(SCENE.instantiate())
	add_child(node)
	node.set_look(ship.type, Faction.FRENCH, ship.ship_class)
	node.add_sample(0.0, ship)
	node.show_at(0.0)
	node.show_guns(_balance.broadside_of(ship))
	return node


func _side_count(ship: Ship) -> int:
	var count: int = 0
	var broadside: Dictionary[int, int] = _balance.broadside_of(ship)
	for gun: int in broadside:
		count += broadside[gun]
	return count


func _drawn(node: ShipNode) -> int:
	return node._guns._deck.instance_count + node._guns._ports.instance_count
