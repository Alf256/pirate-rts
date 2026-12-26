extends GdUnitTestSuite
## La relique du joueur se voit là où elle attend, et plus une fois ramassée.

const PLAYER_ID: int = 1
const GROUND: float = 3.0


func test_a_shrine_shows_a_waiting_relic_only() -> void:
	var display: RelicDisplay = auto_free(RelicDisplay.new())
	add_child(display)
	display.setup(func(_point: Vector2) -> float: return GROUND)
	var view := PlayerView.new()
	display.show_view(view)
	assert_object(display.shrine()).is_null()
	view.relic = Relic.new()
	view.relic.position = Vector2(12, 34)
	display.show_view(view)
	assert_bool(display.shrine().visible).is_true()
	assert_vector(display.shrine().position).is_equal(Vector3(12, GROUND, 34))
	view.relic.carrier_id = 7
	display.show_view(view)
	assert_bool(display.shrine().visible).is_false()
	view.relic = null
	display.show_view(view)
	assert_bool(display.shrine().visible).is_false()
