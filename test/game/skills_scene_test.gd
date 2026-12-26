extends GdUnitTestSuite
## Le livre de bord : les feuilles à signer, l'arbre, son bouton et la touche K.

var _state: Match
var _player: Player
var _screen: SkillsScreen
var _orders: Array[Order] = []


func before_test() -> void:
	_state = Match.new(Balance.new(), 1000)
	_player = _state.add_player(1, Faction.FRENCH)
	_player.skill_points = 1
	_orders.clear()
	_screen = auto_free(preload("res://game/skills/skills_screen.tscn").instantiate())
	add_child(_screen)
	_screen.order_given.connect(func(order: Order) -> void: _orders.append(order))


func test_the_three_sheets_open_at_the_start_and_can_wait() -> void:
	_show()
	assert_bool(_choice().visible).is_true()
	assert_int(_sheets().size()).is_equal(3)
	(_choice().get_node("Desk/Board/Later") as Button).pressed.emit()
	assert_bool(_screen.is_open()).is_false()
	_show()
	assert_bool(_screen.is_open()).is_false()
	_button().pressed.emit()
	assert_bool(_choice().visible).is_true()
	assert_array(_orders).is_empty()


## Le choix est définitif : un clic de travers ne signe rien.
func test_a_specialty_is_signed_in_two_clicks() -> void:
	_show()
	var naval: SpecialtySheet = _sheet(Skill.Specialty.NAVAL)
	_click(naval)
	assert_array(_orders).is_empty()
	assert_str((naval.get_node("Sign") as Label).text).contains("encore")
	_click(_sheet(Skill.Specialty.MILITARY))
	_click(naval)
	assert_array(_orders).is_empty()
	_click(naval)
	assert_array(_order_types()).is_equal([SkillSystem.SPECIALTY_ORDERS[Skill.Specialty.NAVAL]])


func test_the_book_opens_once_signed() -> void:
	_show()
	_player.specialty = Skill.Specialty.NAVAL
	_show()
	assert_bool(_choice().visible).is_false()
	assert_bool(_tree().visible).is_true()
	assert_str(_text("Captain")).is_equal("Capitaine d'escadre")
	assert_str(_text("Points")).contains("1 PC")
	assert_int(_rows().size()).is_equal(8)


func test_a_player_who_comes_back_is_not_asked_again() -> void:
	_player.specialty = Skill.Specialty.MILITARY
	_show()
	assert_bool(_screen.is_open()).is_false()


func test_each_skill_says_if_it_is_learned_available_or_locked() -> void:
	_sign(Skill.Specialty.NAVAL)
	assert_int(_state_of(0)).is_equal(SkillMark.State.AVAILABLE)
	assert_int(_state_of(3)).is_equal(SkillMark.State.LOCKED)
	assert_str(_rows()[3].tooltip_text).contains("une compétence de l'étage précédent")
	assert_str(_reason(1)).is_equal("encore 1 compétence de l'étage I")
	assert_str(_reason(2)).is_equal("encore 2 compétences de l'étage II")
	_player.skills = [Skill.FAIR_WIND]
	_player.skill_points = 0
	_show()
	assert_int(_state_of(0)).is_equal(SkillMark.State.LEARNED)
	assert_int(_state_of(1)).is_equal(SkillMark.State.TOO_DEAR)
	assert_str(_rows()[1].tooltip_text).contains("Il manque 1 point")
	assert_bool((_stage(1).get_node("Heading/Reason") as Label).visible).is_false()
	assert_str(_text("Points")).contains("Plus aucun PC")


func test_a_click_learns_only_what_can_be_learned() -> void:
	_sign(Skill.Specialty.ECONOMIC)
	assert_bool(_rows()[0].disabled).is_false()
	assert_bool(_rows()[7].disabled).is_true()
	_rows()[0].pressed.emit()
	assert_array(_order_types()).is_equal([SkillSystem.ORDERS[Skill.GOOD_HARVESTS]])


func test_the_key_and_escape_close_the_book() -> void:
	_sign(Skill.Specialty.ECONOMIC)
	assert_bool(_screen.is_open()).is_true()
	_press(KEY_K)
	assert_bool(_screen.is_open()).is_false()
	_press(KEY_K)
	assert_bool(_screen.is_open()).is_true()
	_press(KEY_ESCAPE)
	assert_bool(_screen.is_open()).is_false()
	_press(KEY_ESCAPE)
	assert_bool(_screen.is_open()).is_false()


func test_the_button_shines_while_points_are_left() -> void:
	_show()
	assert_bool(_button().is_shining()).is_true()
	assert_str((_button().get_node("Points") as Label).text).is_equal("1")
	_player.skill_points = 0
	_show()
	assert_bool(_button().is_shining()).is_false()
	assert_bool((_button().get_node("Points") as Label).visible).is_false()
	_player.skill_points = 2
	_show()
	assert_bool(_button().is_shining()).is_true()


func test_every_skill_has_its_name_icon_and_true_number() -> void:
	var balance := Balance.new()
	for skill: int in SkillSystem.ORDERS:
		assert_str(SkillText.NAMES[skill]).is_not_empty()
		assert_object(SkillArt.ICONS[skill]).is_not_null()
	assert_str(SkillText.effect(Skill.FAIR_WIND, balance)).is_equal("Navires 8 % plus rapides")
	assert_str(SkillText.effect(Skill.GUNNERS, balance)).is_equal("Canons rechargés 15 % plus vite")
	assert_str(SkillText.effect(Skill.CARPENTERS, balance)).is_equal("1 bois répare 25 points de plus")
	assert_str(SkillText.effect(Skill.ELITE, balance)).is_equal("Unités spéciales 1 niveau plus tôt")
	balance.skill_effects[Skill.FAIR_WIND] = {&"speed": 1.2}
	assert_str(SkillText.effect(Skill.FAIR_WIND, balance)).contains("20 %")


func test_the_tree_fits_its_page() -> void:
	for specialty: int in Skill.STAGES:
		_player.specialty = specialty
		_show()
		await await_idle_frame()
		var page: VBoxContainer = _tree().get_node("Desk/Board/Page")
		assert_float(page.get_combined_minimum_size().y).is_less_equal(618.0)


func _sign(specialty: int) -> void:
	_show()
	_player.specialty = specialty
	_show()


func _show() -> void:
	_screen.show_view(PlayerView.capture(_state, 1))


func _press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	_screen._unhandled_key_input(event)


func _click(sheet: SpecialtySheet) -> void:
	(sheet.get_node("Seal") as TextureButton).pressed.emit()


func _order_types() -> Array:
	return _orders.map(func(order: Order) -> StringName: return order.type)


func _choice() -> SpecialtyChoice:
	return _screen.get_node("SpecialtyChoice")


func _tree() -> SkillTree:
	return _screen.get_node("SkillTree")


func _button() -> SkillsButton:
	return _screen.get_node("SkillsButton")


func _sheets() -> Array[Node]:
	return _choice().get_node("Desk/Board/Sheets").get_children()


func _sheet(specialty: int) -> SpecialtySheet:
	return _sheets().filter(
		func(sheet: SpecialtySheet) -> bool: return sheet.specialty == specialty
	)[0]


func _stage(index: int) -> SkillStage:
	return _tree()._stages[index]


func _rows() -> Array[SkillRow]:
	var rows: Array[SkillRow] = []
	for stage: SkillStage in _tree()._stages:
		rows.append_array(stage._rows)
	return rows


func _state_of(index: int) -> int:
	return (_rows()[index].get_node("Mark") as SkillMark)._state


func _reason(stage: int) -> String:
	return (_stage(stage).get_node("Heading/Reason") as Label).text


func _text(node: String) -> String:
	return (_tree().get_node("Desk/Board/%s" % node) as Label).text
