extends GdUnitTestSuite
## Vérifie l'écume qui suit les navires.

var _ship: ShipNode


func before_test() -> void:
	_ship = auto_free((load("res://game/ships/ship_node.tscn") as PackedScene).instantiate())
	add_child(_ship)


func test_the_wake_grows_while_sailing_and_fades_at_rest() -> void:
	var speed: float = Balance.new().ship_speed
	for second: int in 6:
		_sample(second, Vector2(second * speed, 0.0))
	for second: int in range(6, 12):
		_sample(second, Vector2(5.0 * speed, 0.0))
	_play(0.0, 5.0)
	assert_float(_wake().strength).is_greater(0.9)
	_play(5.0, 11.0)
	assert_float(_wake().strength).is_less(0.1)


func test_a_ship_at_anchor_has_no_wake() -> void:
	_sample(0.0, Vector2.ZERO)
	_sample(5.0, Vector2.ZERO)
	_play(0.0, 5.0)
	assert_float(_wake().strength).is_equal(0.0)


func _wake() -> Wake:
	return _ship.get_node("Wake")


func _sample(time: float, place: Vector2) -> void:
	var ship := Ship.new()
	ship.position = place
	_ship.add_sample(time, ship)


func _play(from: float, to: float) -> void:
	var time: float = from
	while time < to:
		_ship.show_at(time)
		time += 0.05
