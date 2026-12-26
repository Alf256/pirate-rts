extends GdUnitTestSuite
## Une charrette suit sa route sans glisser, fait demi-tour sur ses roues et montre sa charge.

const FRAME: float = 1.0 / 30.0
## Écart admis, en unités : moins que l'épaisseur d'une roue.
const SLIP: float = 0.01

var _cart: CartNode


func before_test() -> void:
	_cart = auto_free(CartNode.new())
	_cart.setup(func(place: Vector2) -> float: return 1.0 + place.x * 0.1)
	add_child(_cart)
	_cart.set_process(false)
	_cart.set_faction(Faction.FRENCH)


## Avance la place donnée par l'hôte sur `road`, et rend le plus grand glissement vu.
func _drive(road: PackedVector2Array, speed: float) -> float:
	var slip: float = 0.0
	for index: int in range(1, road.size()):
		var length: float = road[index - 1].distance_to(road[index])
		var travelled: float = 0.0
		while travelled < length:
			travelled = minf(travelled + speed * FRAME, length)
			slip = maxf(slip, _step(road[index - 1].lerp(road[index], travelled / length)))
	return slip


## Glissement de côté des roues pendant une image.
func _step(target: Vector2, goods: int = Goods.WOOD) -> float:
	_cart.show_state(MapSpace.to_scene(target), goods, false)
	var before: PackedVector2Array = _cart.places()
	_cart._process(FRAME)
	var after: PackedVector2Array = _cart.places()
	var shafts: Vector2 = (after[0] - after[1]).normalized()
	return absf((after[1] - before[1]).cross(shafts))


@warning_ignore("unused_parameter")
func test_the_wheels_never_slide_sideways(speed: float, test_parameters := [[1.0], [2.0], [6.0]]) -> void:
	var road: PackedVector2Array = [
		Vector2.ZERO, Vector2(6, 0), Vector2(9, 3), Vector2(9, 9), Vector2(4, 12),
	]
	_step(road[0])
	assert_float(_drive(road, speed)).is_less(SLIP * speed)
	for frame: int in 90:
		_step(road[-1])
	assert_float(_cart.places()[0].distance_to(road[-1])).is_less(0.05)


func test_an_arrived_cart_stands_still() -> void:
	_step(Vector2.ZERO)
	_drive([Vector2.ZERO, Vector2(5, 0)], 1.0)
	for frame: int in 90:
		_step(Vector2(5, 0))
	var before: PackedVector2Array = _cart.places()
	var gait: float = _cart._gait
	_step(Vector2(5, 0))
	assert_array(_cart.places()).is_equal(before)
	assert_float(_cart._gait).is_equal(gait)


func test_it_turns_back_around_its_wheels() -> void:
	_step(Vector2.ZERO)
	_drive([Vector2.ZERO, Vector2(8, 0)], 1.0)
	var has_turned: bool = false
	for frame: int in 240:
		var axle: Vector2 = _cart.places()[1]
		_step(Vector2(maxf(8.0 - frame * FRAME, 1.0), 0.0))
		if _cart.is_turning():
			has_turned = true
			assert_vector(_cart.places()[1]).is_equal_approx(axle, Vector2.ONE * 0.001)
	assert_bool(has_turned).is_true()
	assert_bool(_cart.is_turning()).is_false()
	var places: PackedVector2Array = _cart.places()
	assert_float((places[0] - places[1]).normalized().x).is_less(-0.9)


func test_each_load_has_its_model_and_an_empty_cart_has_none() -> void:
	var seen: Array[Mesh] = []
	for goods: int in [
		Goods.WOOD, Goods.STONE, Goods.GOLD, Goods.FOOD, Goods.SPICES, Goods.FURS, Goods.RUM,
	]:
		_step(Vector2.ZERO, goods)
		var mesh: Mesh = (_cart._load.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		assert_array(seen).not_contains([mesh])
		seen.append(mesh)
	_step(Vector2.ZERO, Goods.NONE)
	assert_object(_cart._load).is_null()


func test_it_follows_the_slope_and_hides_at_home() -> void:
	_step(Vector2.ZERO)
	_drive([Vector2.ZERO, Vector2(6, 0)], 1.0)
	var model: Node3D = _cart._cart
	assert_float(model.position.y).is_equal_approx(1.0 + _cart.places()[1].x * 0.1, 0.03)
	assert_float(model.basis.x.normalized().y).is_equal_approx(0.0995, 0.01)
	_cart.show_state(Vector3.ZERO, Goods.NONE, true)
	assert_bool(_cart.visible).is_false()
