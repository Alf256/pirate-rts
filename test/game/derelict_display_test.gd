extends GdUnitTestSuite
## Les épaves à explorer que le joueur connaît se voient sur la mer, avec leur avancement.


func test_a_known_derelict_shows_how_far_its_exploration_is() -> void:
	var display: DerelictDisplay = auto_free(DerelictDisplay.new())
	add_child(display)
	var view := PlayerView.new()
	display.show_view(view)
	assert_int(display.get_child_count()).is_equal(0)
	var derelict := Derelict.new()
	derelict.id = 4
	derelict.position = Vector2(12, 34)
	view.derelicts[4] = derelict
	display.show_view(view)
	assert_vector(display.node_for(4).position).is_equal(Vector3(12, 0, 34))
	assert_str(_text_of(display)).is_equal("Épave à explorer")
	derelict.progress = 0.4
	display.show_view(view)
	assert_str(_text_of(display)).contains("40 %")
	view.derelicts.clear()
	display.show_view(view)
	assert_object(display.node_for(4)).is_null()


func test_a_notice_lists_what_was_found() -> void:
	var text: String = ScorePanel.describe_finds({"loads": {Goods.GOLD: 1, Goods.WOOD: 2}, "left": 0})
	assert_str(text).contains("1 or").contains("2 bois").not_contains("cale")
	assert_str(ScorePanel.describe_finds({"loads": {Goods.GOLD: 1}, "left": 2})).contains("cale")


func _text_of(display: DerelictDisplay) -> String:
	return (display.node_for(4).find_children("*", "Label3D", true, false)[0] as Label3D).text
