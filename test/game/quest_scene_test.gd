extends GdUnitTestSuite
## Quêtes à l'écran : la ligne, le parchemin et ses réponses, et le voyageur sur le quai.

var _state: Match
var _player: Player
var _panel: QuestPanel
var _orders: Array[Order] = []


func before_test() -> void:
	_state = Match.new(Balance.new(), 1000)
	_player = _state.add_player(1, Faction.PIRATE)
	_state.add_port(1, Vector2.ZERO)
	_orders.clear()
	_panel = auto_free(preload("res://game/quests/quest_panel.tscn").instantiate())
	add_child(_panel)
	_panel.order_given.connect(func(order: Order) -> void: _orders.append(order))


func test_nothing_shows_without_a_quest() -> void:
	_show()
	assert_int(_panel.get_child_count()).is_equal(0)


func test_an_offered_quest_opens_its_parchment() -> void:
	_offer(&"tavern_feast")
	assert_bool(_sheet().visible).is_true()
	assert_str(_text("%Title")).is_equal("Fête à la taverne")
	assert_str(_text("%Goal")).is_equal("Fabriquez-y 4 cargaisons de rhum")
	assert_str(_text("%Reward")).is_equal("1 point de compétence, 10 or et 25 points de score")
	assert_str(_strip().text).contains("Nouvelle quête")


func test_the_player_accepts_or_refuses() -> void:
	var quest: Quest = _offer(&"tavern_feast")
	(_card().get_node("%Accept") as TextureButton).pressed.emit()
	(_card().get_node("%Decline") as Button).pressed.emit()
	assert_array(_orders.map(func(order: Order) -> StringName: return order.type)).is_equal(
		[QuestSystem.ACCEPT, QuestSystem.DECLINE]
	)
	assert_int(_orders[0].target_id).is_equal(quest.id)


func test_later_folds_the_parchment_and_the_line_opens_it_again() -> void:
	_offer(&"tavern_feast")
	(_card().get_node("%Later") as Button).pressed.emit()
	assert_bool(_sheet().visible).is_false()
	_show()
	assert_bool(_sheet().visible).is_false()
	_strip().pressed.emit()
	assert_bool(_sheet().visible).is_true()
	assert_array(_orders).is_empty()


func test_the_line_shows_the_progress_without_any_menu() -> void:
	var quest: Quest = _offer(&"tavern_feast")
	quest.is_accepted = true
	quest.progress = 2
	_show()
	assert_str(_strip().text).contains("Fête à la taverne").contains("2 / 4")
	assert_bool((_card().get_node("%Accept") as TextureButton).visible).is_false()
	assert_str((_card().get_node("%Decline") as Button).text).is_equal("Abandonner")


func test_the_quest_names_its_colony_and_a_click_goes_there() -> void:
	var port: Port = _state.ports_of(1)[0]
	port.port_name = "Port-Margot"
	port.position = Vector2(120, 80)
	_offer(&"tavern_feast")
	var points: Array[Vector2] = []
	_panel.shown_on_map.connect(func(point: Vector2) -> void: points.append(point))
	var colony: Button = _card().get_node("%Colony")
	assert_str(colony.text).is_equal("Quête pour Port-Margot")
	assert_str(_strip().text).contains("Port-Margot")
	colony.pressed.emit()
	assert_array(points).is_equal([port.position])
	# Replier la ligne laisse la caméra où elle est ; l'ouvrir l'emmène à la colonie.
	_strip().pressed.emit()
	assert_int(points.size()).is_equal(1)
	_strip().pressed.emit()
	assert_int(points.size()).is_equal(2)


func test_a_finished_quest_leaves_the_screen() -> void:
	_offer(&"tavern_feast")
	_player.quests.clear()
	_show()
	await await_idle_frame()
	assert_int(_panel.get_child_count()).is_equal(0)


func test_each_goal_has_its_sentence() -> void:
	var balance := Balance.new()
	for kind: QuestKind in balance.quests:
		for times: int in 2:
			var quest: Quest = kind.quest_after(times, balance.soldiers_highest_level())
			assert_str(QuestText.goal(quest, kind, kind.factions[0])).contains(str(quest.count))
	var governor: QuestKind = balance.quest_kind(&"governor_feast")
	assert_str(QuestText.goal(governor.quest_after(1, 3), governor, Faction.FRENCH)).is_equal(
		"Recrutez-y 3 unités de mousquetaires de niveau 2"
	)


func test_the_traveller_waits_on_the_quay_until_the_answer() -> void:
	var ports: PortDisplay = auto_free(PortDisplay.new())
	add_child(ports)
	ports.setup(SeaMap.open_sea(), func(_point: Vector2) -> float: return 0.0)
	ports.show_view(PlayerView.capture(_state, 1))
	assert_array(_travellers(ports)).is_empty()
	var quest: Quest = _offer(&"tavern_feast")
	ports.show_view(PlayerView.capture(_state, 1))
	assert_int(_travellers(ports).size()).is_equal(1)
	quest.is_accepted = true
	ports.show_view(PlayerView.capture(_state, 1))
	var traveller: Traveller = _travellers(ports)[0]
	traveller._process(60.0)
	traveller._process(0.1)
	await await_idle_frame()
	assert_array(_travellers(ports)).is_empty()


func _travellers(ports: PortDisplay) -> Array[Node]:
	return ports.find_children("*", "Traveller", true, false)


func _offer(kind_id: StringName) -> Quest:
	var quest: Quest = _state.balance.quest_kind(kind_id).quest_after(0, 3)
	QuestSystem.offer(_state, _player, quest, _state.ports_of(1)[0])
	_show()
	return quest


func _show() -> void:
	_panel.show_view(PlayerView.capture(_state, 1))


func _card() -> QuestCard:
	return _panel.get_child(0)


func _strip() -> Button:
	return _card().get_node("Strip")


func _sheet() -> Control:
	return _card().get_node("Sheet")


func _text(path: NodePath) -> String:
	return (_card().get_node(path) as Label).text
