extends GdUnitTestSuite
## Le livre de bord : les feuilles à signer, l'arbre, son bouton et la touche K.

const SHEET_WIDTH: float = 340.0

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
	var naval: SpecialtySheet = _sheet(Skill.Specialty.ROYAL_NAVY)
	_click(naval)
	assert_array(_orders).is_empty()
	assert_str((naval.get_node("Sign") as Label).text).contains("encore")
	_click(_sheet(Skill.Specialty.PRIVATEERING))
	_click(naval)
	assert_array(_orders).is_empty()
	_click(naval)
	assert_array(_order_texts()).is_equal(["ROYAL_NAVY"])


func test_the_book_opens_once_signed() -> void:
	_show()
	_player.specialty = Skill.Specialty.ROYAL_NAVY
	_show()
	assert_bool(_choice().visible).is_false()
	assert_bool(_tree().visible).is_true()
	assert_str(_text("Captain")).is_equal("Capitaine de vaisseau")
	assert_str(_text("Points")).contains("1 PC")
	assert_int(_rows().size()).is_equal(8)


## Posées sur le bureau, les pièces ne cachent aucun texte et ne prennent aucun clic.
func test_the_coins_lie_clear_of_the_writing() -> void:
	_show()
	var coins: TextureRect = _choice().get_node("Desk/Board/Coins")
	assert_int(coins.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	assert_bool(coins.get_global_rect().intersects((_sheet(Skill.Specialty.ROYAL_NAVY).get_node("Seal") as Control).get_global_rect())).is_false()
	_player.specialty = Skill.Specialty.ROYAL_NAVY
	_show()
	coins = _tree().get_node("Desk/Board/Coins")
	assert_int(coins.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)


func test_a_player_who_comes_back_is_not_asked_again() -> void:
	_player.specialty = Skill.Specialty.PRIVATEERING
	_show()
	assert_bool(_screen.is_open()).is_false()


func test_each_skill_says_if_it_is_learned_available_or_locked() -> void:
	_sign(Skill.Specialty.ROYAL_NAVY)
	assert_int(_state_of(0)).is_equal(SkillMark.State.AVAILABLE)
	assert_int(_state_of(3)).is_equal(SkillMark.State.LOCKED)
	assert_str(_rows()[3].tooltip_text).contains("une compétence de l'étage précédent")
	assert_str(_reason(1)).is_equal("encore 1 compétence de l'étage I")
	assert_str(_reason(2)).is_equal("encore 2 compétences de l'étage II")
	_player.skills = [&"battle_line"]
	_player.skill_points = 0
	_show()
	assert_int(_state_of(0)).is_equal(SkillMark.State.LEARNED)
	assert_int(_state_of(1)).is_equal(SkillMark.State.TOO_DEAR)
	assert_str(_rows()[1].tooltip_text).contains("Il manque 1 point")
	assert_bool((_stage(1).get_node("Heading/Reason") as Label).visible).is_false()
	assert_str(_text("Points")).contains("Plus aucun PC")


func test_a_click_learns_only_what_can_be_learned() -> void:
	_sign(Skill.Specialty.EAST_INDIA_TREATY)
	assert_bool(_rows()[0].disabled).is_false()
	assert_bool(_rows()[7].disabled).is_true()
	_rows()[0].pressed.emit()
	assert_array(_order_texts()).is_equal(["good_harvests"])


func test_the_key_and_escape_close_the_book() -> void:
	_sign(Skill.Specialty.EAST_INDIA_TREATY)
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
	for skill: Skill in Balance.skill_list.values():
		assert_str(skill.title).is_not_empty()
		assert_object(SkillArt.icon(skill)).is_not_null()
		assert_bool(skill.effect_text().contains("%d")).is_false()
	assert_str(_effect_of(&"fair_wind")).is_equal("Navires 8 % plus rapides")
	assert_str(_effect_of(&"gunners")).is_equal("Canons rechargés 15 % plus vite")
	assert_str(_effect_of(&"handling")).is_equal("Navires : virage 20 % plus rapide")
	assert_str(_effect_of(&"carpenters")).is_equal("1 bois répare 25 points de plus")
	assert_str(_effect_of(&"elite")).is_equal("Unités spéciales 1 niveau plus tôt")
	assert_str(Skill.create(
		&"", "", "Navires %d %% plus rapides", 0, [], {&"speed": 1.2}
	).effect_text()).is_equal("Navires 20 % plus rapides")
	assert_str(Skill.create(
		&"", "", "Débloque la lettre de marque", 0, [], {}, {&"letter_of_marque": 1}
	).effect_text()).is_equal("Débloque la lettre de marque")


func test_each_faction_sees_only_its_own_sheets() -> void:
	for faction: int in [Faction.PIRATE, Faction.FRENCH, Faction.SPANISH]:
		_player.faction = faction
		_show()
		assert_array(_sheets().map(
			func(sheet: SpecialtySheet) -> int: return sheet.specialty
		)).is_equal(Skill.SPECIALTIES[faction])
		for sheet: SpecialtySheet in _sheets():
			for part: String in ["Specialty", "Promise"]:
				var label: Label = sheet.get_node(part)
				assert_str(label.text).is_not_empty()
				assert_float(label.get_minimum_size().x).is_less_equal(SHEET_WIDTH)


func test_the_tree_fits_its_page() -> void:
	for specialty: int in Skill.Specialty.values().slice(1):
		_player.specialty = specialty
		_show()
		await await_idle_frame()
		var page: VBoxContainer = _tree().get_node("Desk/Board/Page")
		assert_float(page.get_combined_minimum_size().y).is_less_equal(618.0)


func _sign(specialty: int) -> void:
	_show()
	_player.specialty = specialty
	_show()


func _effect_of(skill_id: StringName) -> String:
	return Balance.skill_list[skill_id].effect_text()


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


func _order_texts() -> Array:
	return _orders.map(func(order: Order) -> String: return order.text)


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
