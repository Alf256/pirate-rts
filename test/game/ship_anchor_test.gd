extends GdUnitTestSuite
## L'ancre et les voiles d'un navire au mouillage, et son bouton.

const NODE: PackedScene = preload("res://game/ships/ship_node.tscn")


## Chaque navire range toutes ses voiles contre ce qui les tient, et l'ancre longe la coque.
func test_every_ship_furls_its_sails_and_drops_its_anchor() -> void:
	for look: int in ShipModels.SCENES:
		var model: Node3D = auto_free(ShipModels.create(look as ShipModels.Look, Faction.FRENCH))
		if look in ShipModels.FISHING_BOATS.values() or look in ShipModels.CANOES:
			assert_object(model.find_child(ShipAnchor.PART, true, false)).is_null()
			continue
		var cloth: MeshInstance3D = model.find_child("cloth", true, false)
		var before: AABB = cloth.mesh.get_aabb()
		SailFurl.prepare(cloth)
		assert_vector(cloth.mesh.get_aabb().size).is_equal_approx(before.size, Vector3.ONE * 0.01)
		var moved: int = 0
		for surface: int in cloth.mesh.get_surface_count():
			var arrays: Array = cloth.mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var places: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM0]
			assert_int(places.size()).is_equal(points.size() * 3)
			for index: int in points.size():
				var place := Vector3(places[index * 3], places[index * 3 + 1], places[index * 3 + 2])
				moved += int(place.distance_to(points[index]) > 0.5)
				assert_bool(before.grow(0.01).has_point(place)).is_true()
		assert_int(moved).is_greater(100)
		var bower: Vector3 = (model.find_child(ShipAnchor.PART, true, false) as Node3D).position
		assert_float(bower.x).is_greater(2.0)
		assert_float(bower.z).is_less(-0.4)
		var anchor: ShipAnchor = auto_free(ShipAnchor.create(model, 1.0))
		assert_float(anchor._length).is_between(0.4, 2.5)
		assert_float(bower.y).is_greater(anchor._length)
		assert_float(anchor._anchor.position.x).is_equal_approx(bower.x, 0.01)
		assert_float(anchor._anchor.position.z).is_equal_approx(bower.z, 0.01)
		assert_float(anchor._anchor.position.y).is_less(-2.0)


## Elle accélère dans l'air, l'eau la freine, puis le cabestan la remonte sans à-coup.
func test_it_falls_then_sinks_then_is_hauled_up() -> void:
	var model: Node3D = auto_free(ShipModels.create(ShipModels.Look.FRIGATE, Faction.FRENCH))
	var hung: Transform3D = (model.find_child(ShipAnchor.PART, true, false) as Node3D).transform
	var anchor: ShipAnchor = auto_free(ShipAnchor.create(model))
	add_child(anchor)
	var parts: int = anchor.get_child_count()
	var step: float = 1.0 / 60.0
	var speeds: Array[float] = []
	var entry: int = -1
	for index: int in 200:
		var before: float = anchor._depth
		anchor.advance(index / 180.0, true, step, Vector3.DOWN)
		speeds.append((anchor._depth - before) / step)
		if entry < 0 and anchor.get_child_count() > parts:
			entry = index
	assert_int(entry).is_between(10, 90)
	assert_float(speeds[entry - 1]).is_greater(speeds[2] * 3.0)
	assert_float(speeds[entry + 40]).is_equal_approx(ShipAnchor.SINK_SPEED, 0.15)
	assert_float(anchor._depth).is_equal(ShipAnchor.DEPTH)
	assert_int(anchor.get_child_count()).is_equal(parts + 1)
	for index: int in 361:
		var before: float = anchor._depth
		anchor.advance(1.0 - index / 360.0, false, step, Vector3.DOWN)
		assert_float(before - anchor._depth).is_between(-0.0001, 0.03)
	assert_bool(anchor.visible).is_false()
	assert_bool(anchor._anchor.transform.is_equal_approx(hung)).is_true()


## La chaîne va du bossoir à l'ancre, sans trou, et pend d'aplomb quand le navire roule.
func test_its_chain_hangs_straight_from_a_rolling_ship() -> void:
	var model: Node3D = auto_free(ShipModels.create(ShipModels.Look.FRIGATE, Faction.FRENCH))
	var anchor: ShipAnchor = auto_free(ShipAnchor.create(model, 1.0))
	var bower: Vector3 = anchor._bower
	var roll := Basis(Vector3.RIGHT, 0.2)
	anchor.advance(1.0, false, 0.1, roll.inverse() * Vector3.DOWN)
	var hang: Vector3 = roll * (anchor._anchor.position - bower)
	assert_float(Vector2(hang.x, hang.z).length()).is_less(0.01)
	var links: MultiMesh = anchor._chain.multimesh
	assert_int(links.visible_instance_count).is_greater(30)
	var top: float = ShipAnchor.link_height(links.visible_instance_count - 1)
	assert_float(top).is_between(ShipAnchor.DEPTH - ShipAnchor.LINK_GAP * 1.6, ShipAnchor.DEPTH)


## Un navire découvert déjà à l'ancre n'y jette pas son ancre une seconde fois.
func test_a_ship_first_seen_at_anchor_is_already_still() -> void:
	var node: ShipNode = auto_free(NODE.instantiate())
	add_child(node)
	node.add_sample(0.0, Ship.new())
	node.show_at(0.0)
	node.show_anchor(1.0)
	node.set_look(ShipType.FRIGATE, Faction.FRENCH)
	node.show_at(0.1)
	assert_float(node._furled).is_equal_approx(1.0, 0.001)
	assert_float(node._anchor._depth).is_equal_approx(ShipAnchor.DEPTH, 0.01)


func test_it_stops_rocking_smoothly() -> void:
	var node: ShipNode = auto_free(NODE.instantiate())
	add_child(node)
	node.set_look(ShipType.FRIGATE, Faction.FRENCH)
	node.add_sample(0.0, Ship.new())
	node.show_anchor(0.0)
	var time: float = 0.0
	var swings: Array[float] = [0.0, 0.0]
	for step: int in 1200:
		time += 1.0 / 60.0
		if step == 600:
			node.show_anchor(1.0)
		var share: float = node._anchor_share
		node.show_at(time)
		assert_float(absf(node._anchor_share - share)).is_less(0.1)
		if step < 600 or step >= 780:
			var part: int = int(step >= 600)
			swings[part] = maxf(swings[part], absf(node._model.rotation.x))
	assert_float(swings[1]).is_less(swings[0] * 0.2)
	assert_bool(node._anchor.visible).is_true()
	node.show_anchor(0.0)
	for _step: int in 300:
		time += 1.0 / 60.0
		node.show_at(time)
	assert_bool(node._anchor.visible).is_false()


func test_the_button_drops_weighs_and_tells_the_wait() -> void:
	var button: AnchorButton = auto_free(AnchorButton.new())
	button.map = SeaMap.open_sea()
	add_child(button)
	var orders: Array[Order] = []
	button.order_given.connect(func(order: Order) -> void: orders.append(order))
	var ship := Ship.new()
	ship.id = 7
	button.show_ships([ship], Balance.new())
	assert_bool(button.visible).is_false()
	button.map.islands = [PackedVector2Array([Vector2(30, 0), Vector2(60, 30), Vector2(60, -30)])]
	button.show_ships([ship], Balance.new())
	assert_bool(button.visible).is_true()
	assert_str(button.tooltip_text).contains("Jeter l'ancre").contains("10 points")
	button.pressed.emit()
	ship.is_anchoring = true
	ship.anchor = 1.0
	button.show_ships([ship], Balance.new())
	assert_str(button.tooltip_text).contains("Lever l'ancre").contains("6 secondes")
	button.pressed.emit()
	assert_str(orders[0].type).is_equal(AnchorSystem.DROP)
	assert_str(orders[1].type).is_equal(AnchorSystem.WEIGH)
	ship.is_anchoring = false
	ship.anchor = 0.5
	button.show_ships([ship], Balance.new())
	assert_bool(button.disabled).is_true()
	assert_str(button.text).is_equal("3 s")
