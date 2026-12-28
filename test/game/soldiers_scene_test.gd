extends GdUnitTestSuite
## Recruter, choisir et envoyer des soldats dans la scène de partie, à la souris.

const PLAYER_ID: int = 1
const ENEMY_ID: int = 2
const SHIP_PLACE: Vector2 = Vector2(-30, 30)
const BARRACKS: Vector2 = Vector2(0, -16)
const EMPTY_PLACE: Vector2 = Vector2(-50, -10)

var _state: Match
var _client: RecordingClient
var _scene: MatchScene
var _camera: MatchCamera
var _bar: ControlBar
var _unit: Soldiers
var _ship: Ship
var _port: Port


class RecordingClient:
	extends MatchClient
	var orders: Array[Order] = []

	func send_order(order: Order) -> void:
		orders.append(order)


func before_test() -> void:
	var map := SeaMap.open_sea()
	_state = Match.new(Balance.new(), 1000, map)
	_state.add_player(PLAYER_ID, Faction.SPANISH)
	_state.add_player(ENEMY_ID, Faction.PIRATE)
	_ship = _state.add_ship(PLAYER_ID, SHIP_PLACE)
	_port = _state.add_port(PLAYER_ID, Vector2.ZERO)
	_port.add_building(Building.FORT, BARRACKS)
	_unit = _state.add_soldiers(PLAYER_ID, Vector2(20, 14))
	_client = auto_free(RecordingClient.new())
	_scene = TestMatchScene.create()
	_scene.setup(_client, map)
	add_child(auto_free(_scene))
	_show()
	await await_idle_frame()
	_camera = _scene.get_node("MatchCamera")
	_camera.look_at_map(Vector2.ZERO)
	_bar = _scene.get_node("Interface/ControlBar")


func test_a_building_where_this_side_does_not_recruit_says_what_to_build() -> void:
	_port.remove_building(0)
	_port.add_building(Building.TAVERN, BARRACKS)
	_show()
	_click(BARRACKS, MOUSE_BUTTON_LEFT)
	_show()
	var tavern: BarracksMenu = _bar.get_node("%BarracksMenu")
	assert_bool(tavern.visible).is_true()
	assert_bool((_bar.get_node("%PortMenu") as PortMenu).visible).is_false()
	var button: ActionButton = tavern.button_for(SoldiersSystem.RECRUIT)
	assert_bool(button.disabled).is_true()
	assert_str(button.tooltip_text).contains("Bâtissez un Fort")


func test_a_barracks_offers_the_unit_of_its_side_and_its_price() -> void:
	_port.stockpile = {Goods.FOOD: 1}
	_click(BARRACKS, MOUSE_BUTTON_LEFT)
	_show()
	var button: ActionButton = _recruit_button()
	assert_str((button.get_node("Content/Caption") as Label).text).is_equal("Conquistadors")
	assert_bool(button.disabled).is_true()
	assert_str(button.tooltip_text).contains("Prix : 2 nourriture, 1 poudre noire").contains("Il manque")
	_port.stockpile = {Goods.FOOD: 2, Goods.GUNPOWDER: 1}
	_show()
	assert_bool(button.disabled).is_false()
	button.pressed.emit()
	assert_str(_client.orders[0].type).is_equal(SoldiersSystem.RECRUIT)
	assert_int(_client.orders[0].target_id).is_equal(_port.id)
	for _count: int in _state.balance.max_soldiers - 1:
		_state.add_soldiers(PLAYER_ID, Vector2(20, -14))
	_show()
	assert_bool(_recruit_button().disabled).is_true()


func test_a_better_barracks_offers_the_special_unit() -> void:
	_port.stockpile = {Goods.FOOD: 2, Goods.WOOD: 3, Goods.STONE: 1}
	_click(BARRACKS, MOUSE_BUTTON_LEFT)
	_show()
	var button: ActionButton = _actions().button_for(SoldiersSystem.RECRUIT_SPECIAL)
	assert_str((button.get_node("Content/Caption") as Label).text).is_equal("Piquiers")
	assert_str(button.tooltip_text).contains("niveau 2")
	assert_object((button.get_node("Content/Icon") as TextureRect).texture).is_same(
		Portraits.SPECIALISTS[SoldiersWeapon.PIKE]
	)
	assert_bool(button.disabled).is_true()
	_port.building_levels[0] = 2
	_show()
	button = _actions().button_for(SoldiersSystem.RECRUIT_SPECIAL)
	assert_bool(button.disabled).is_false()
	button.pressed.emit()
	assert_str(_client.orders[0].type).is_equal(SoldiersSystem.RECRUIT_SPECIAL)


func test_the_fort_leaves_special_units_their_weapon() -> void:
	_port.stockpile = {Goods.WOOD: 3, Goods.STONE: 3, Goods.GUNPOWDER: 3}
	_unit.position = Vector2(200, 0)
	_state.add_soldiers(PLAYER_ID, BARRACKS + Vector2(12, 0), SoldiersWeapon.PIKE)
	_click(BARRACKS, MOUSE_BUTTON_LEFT)
	_show()
	var sword: ActionButton = _actions().button_for(WeaponSystem.ORDERS[SoldiersWeapon.SWORD])
	assert_bool(sword.disabled).is_true()
	assert_str(sword.tooltip_text).contains("garde son arme")


func test_special_units_carry_their_gear_and_a_barrel_counts_down() -> void:
	var display: SoldiersDisplay = _scene.get_node("SoldiersDisplay")
	for weapon: int in [SoldiersWeapon.CANNON, SoldiersWeapon.PIKE, SoldiersWeapon.POWDER_BARREL]:
		var unit: Soldiers = _state.add_soldiers(PLAYER_ID, Vector2(20, -14), weapon)
		_show()
		assert_int(display.node_for(unit.id).standing_count()).is_equal(unit.count)
		assert_bool(display.node_for(unit.id)._cannon != null).is_equal(weapon == SoldiersWeapon.CANNON)
		assert_str(SoldiersHover.describe(unit, _state_view())).is_equal(
			"%d %s" % [unit.count, Soldiers.SPECIAL_NAMES[weapon].to_lower()]
		)
	var barrel := PowderBarrel.new()
	barrel.id = 900
	barrel.owner_id = ENEMY_ID
	barrel.position = BARRACKS + Vector2(0, 3)
	barrel.time_left = 2.4
	_state.barrels[barrel.id] = barrel
	_show()
	var barrels: BarrelDisplay = _scene.get_node("BarrelDisplay")
	assert_str((barrels.node_for(900).get_node("Countdown") as Label3D).text).is_equal("3 s")
	_state.barrels.clear()
	_show()
	assert_object(barrels.node_for(900)).is_null()


func test_nothing_is_written_above_soldiers_ashore() -> void:
	_state.add_soldiers(ENEMY_ID, Vector2(30, 14))
	_show()
	var display: SoldiersDisplay = _scene.get_node("SoldiersDisplay")
	assert_array(display.find_children("*", "Label3D", true, false)).is_empty()


func test_a_bar_shows_who_is_chosen_or_just_hit() -> void:
	var display: SoldiersDisplay = _scene.get_node("SoldiersDisplay")
	var bar: HullBar = display._bars[_unit.id]
	assert_bool(bar.visible).is_false()
	_click(_unit.position, MOUSE_BUTTON_LEFT)
	assert_bool(bar.visible).is_true()
	_click(EMPTY_PLACE, MOUSE_BUTTON_LEFT)
	assert_bool(bar.visible).is_false()
	_unit.count -= 3
	_show()
	assert_bool(bar.visible).is_true()
	assert_float(bar.get_instance_shader_parameter(&"ratio") as float).is_equal_approx(0.5, 0.01)
	_state.time += SoldiersDisplay.HIT_TIME + 1.0
	_show()
	assert_bool(bar.visible).is_false()


func test_hovering_an_enemy_tells_how_many_they_are() -> void:
	var enemy: Soldiers = _state.add_soldiers(ENEMY_ID, Vector2(34, 14))
	enemy.level = 2
	enemy.count = 4
	_show()
	var hover: SoldiersHover = _scene._soldiers_hover
	# Sinon la vue glisse : la souris du système est au bord de l'écran.
	_camera.set_process(false)
	await _hover(enemy.position)
	assert_bool(hover.visible).is_true()
	assert_str(hover._text.text).is_equal("4 boucaniers  ·  Niv. 2")
	await _hover(EMPTY_PLACE)
	assert_bool(hover.visible).is_false()
	# Sur l'interface, rien : le mouvement ne revient pas à la carte.
	await _hover(enemy.position)
	hover._input(InputEventMouseMotion.new())
	await await_idle_frame()
	assert_bool(hover.visible).is_false()


func test_one_menu_opens_on_the_port_and_on_its_fort() -> void:
	var port_menu: PortMenu = _bar.get_node("%PortMenu")
	for place: Vector2 in [_port.position, BARRACKS]:
		_click(place, MOUSE_BUTTON_LEFT)
		assert_bool(port_menu.visible).is_true()
		assert_bool((_bar.get_node("%BarracksMenu") as BarracksMenu).visible).is_false()
		assert_object(_actions().button_for(ConstructionSystem.BUILD)).is_not_null()
		assert_object(_actions().button_for(SoldiersSystem.RECRUIT)).is_not_null()
		_click(EMPTY_PLACE, MOUSE_BUTTON_LEFT)
		assert_bool(port_menu.visible).is_false()
	_click(BARRACKS, MOUSE_BUTTON_LEFT)
	assert_str(_actions().button_for(BuildingActions.UPGRADES[Building.FORT]).tooltip_text) \
		.contains("2 fois plus vite")
	assert_str((_actions().get_node("%Status") as Label).text).contains("Fort niveau 1")


func test_without_its_fort_the_port_menu_has_no_soldiers() -> void:
	_click(_port.position, MOUSE_BUTTON_LEFT)
	_actions().show_group(PortActions.Group.SOLDIERS)
	var tab: Button = _actions().get_node("Groups/Soldiers")
	assert_bool(tab.visible).is_true()
	_port.remove_building(0)
	_show()
	assert_bool(_actions().visible).is_true()
	assert_bool(tab.visible).is_false()
	assert_object(_actions().button_for(SoldiersSystem.RECRUIT)).is_null()
	assert_object(_actions().button_for(ConstructionSystem.BUILD)).is_not_null()


func test_the_fort_arms_and_refills_the_units_nearby() -> void:
	_port.stockpile = {Goods.FOOD: 9}
	_unit.position = Vector2(200, 0)
	_click(BARRACKS, MOUSE_BUTTON_LEFT)
	_show()
	var sword: StringName = WeaponSystem.ORDERS[SoldiersWeapon.SWORD]
	for key: StringName in [sword, LandCombatSystem.REFILL]:
		assert_bool(_actions().button_for(key).disabled).is_true()
		assert_str(_actions().button_for(key).tooltip_text).contains("Aucune unité")
	_unit.position = BARRACKS + Vector2(12, 0)
	_unit.count = 4
	_show()
	assert_str(
		_actions().button_for(WeaponSystem.ORDERS[SoldiersWeapon.ARQUEBUS]).tooltip_text
	).contains("la portent déjà")
	assert_str(_actions().button_for(LandCombatSystem.REFILL).tooltip_text).contains("3 secondes")
	assert_str(_actions().button_for(sword).tooltip_text).not_contains("Prix")
	for key: StringName in [sword, LandCombatSystem.REFILL]:
		assert_bool(_actions().button_for(key).disabled).is_false()
		_actions().button_for(key).pressed.emit()
		assert_str(_client.orders.back().type).is_equal(key)
		assert_int(_client.orders.back().target_id).is_equal(_unit.id)


func test_a_click_chooses_them_and_a_right_click_sends_them() -> void:
	_click(EMPTY_PLACE, MOUSE_BUTTON_RIGHT)
	assert_array(_client.orders).is_empty()
	_click(_unit.position, MOUSE_BUTTON_LEFT)
	assert_bool(_is_panel_shown()).is_true()
	assert_str((_bar.get_node("%SoldiersPanel/%SoldiersState") as Label).text).contains("6/6")
	_click(EMPTY_PLACE, MOUSE_BUTTON_RIGHT)
	assert_array(_client.orders).has_size(1)
	assert_str(_client.orders[0].type).is_equal(SoldiersSystem.MOVE)
	assert_int(_client.orders[0].target_id).is_equal(_unit.id)
	assert_float(_client.orders[0].target.distance_to(EMPTY_PLACE)).is_less(8.0)
	_click(SHIP_PLACE, MOUSE_BUTTON_RIGHT)
	assert_str(_client.orders[1].type).is_equal(SoldiersSystem.EMBARK)
	assert_array(_client.orders[1].ship_ids).is_equal([_ship.id])


func test_a_double_right_click_makes_them_run() -> void:
	_click(_unit.position, MOUSE_BUTTON_LEFT)
	_click(EMPTY_PLACE, MOUSE_BUTTON_RIGHT)
	_click(EMPTY_PLACE, MOUSE_BUTTON_RIGHT, true)
	assert_array(_client.orders).has_size(2)
	assert_str(_client.orders[0].type).is_equal(SoldiersSystem.MOVE)
	assert_str(_client.orders[1].type).is_equal(SoldiersSystem.RUN)
	assert_int(_client.orders[1].target_id).is_equal(_unit.id)


func test_choosing_something_else_or_embarking_drops_them() -> void:
	for place: Vector2 in [SHIP_PLACE, _port.position, EMPTY_PLACE]:
		_click(_unit.position, MOUSE_BUTTON_LEFT)
		assert_bool(_is_panel_shown()).is_true()
		_click(place, MOUSE_BUTTON_LEFT)
		assert_bool(_is_panel_shown()).is_false()
	_click(_unit.position, MOUSE_BUTTON_LEFT)
	_unit.ship_id = _ship.id
	_show()
	assert_bool(_is_panel_shown()).is_false()


func test_a_ship_shows_the_soldiers_it_carries() -> void:
	_click(SHIP_PLACE, MOUSE_BUTTON_LEFT)
	var aboard: Label = _bar.get_node("%ShipPanel/%HoldText")
	assert_str(aboard.text).not_contains("conquistadors")
	_unit.ship_id = _ship.id
	_unit.position = _ship.position
	_show()
	assert_str(aboard.text).contains("6 conquistadors à bord")
	assert_str((_bar.get_node("%ShipHelp") as Label).tooltip_text).contains("débarquer")
	var fleet: FleetDisplay = _scene.get_node("FleetDisplay")
	var sign_label: Label3D = fleet.node_for(_ship.id).get_node("SoldiersLabel")
	assert_bool(sign_label.visible).is_true()
	assert_str(sign_label.text).is_equal("6 conquistadors")
	assert_object((_scene.get_node("SoldiersDisplay") as SoldiersDisplay).node_for(_unit.id)).is_null()


func test_a_ship_lands_its_soldiers_with_a_right_click_on_land() -> void:
	# Une petite île devant le navire : la mer d'essai n'a pas de terre.
	var map := SeaMap.open_sea()
	map.bounds = Rect2(-600, -600, 1200, 1200)
	map.islands = [PackedVector2Array([
		Vector2(-60, -160), Vector2(60, -160), Vector2(60, -40), Vector2(-60, -40)
	])]
	var orders: OrderInput = _scene.get_node("OrderInput")
	orders.setup(map)
	_click(SHIP_PLACE, MOUSE_BUTTON_LEFT)
	_click(Vector2(0, -55), MOUSE_BUTTON_RIGHT)
	assert_str(_client.orders[0].type).is_equal(MovementSystem.MOVE)
	_unit.ship_id = _ship.id
	_show()
	_click(Vector2(0, -55), MOUSE_BUTTON_RIGHT)
	assert_str(_client.orders[1].type).is_equal(SoldiersSystem.LAND)
	assert_array(_client.orders[1].ship_ids).is_equal([_ship.id])
	assert_float(map.height_at(_client.orders[1].target)).is_greater(0.0)


func test_enemy_soldiers_are_shown_but_cannot_be_chosen() -> void:
	var enemy: Soldiers = _state.add_soldiers(ENEMY_ID, Vector2(-10, -30))
	_show()
	var display: SoldiersDisplay = _scene.get_node("SoldiersDisplay")
	assert_object(display.node_for(enemy.id)).is_not_null()
	_click(enemy.position, MOUSE_BUTTON_LEFT)
	assert_bool(_is_panel_shown()).is_false()


func test_every_soldier_of_the_unit_is_drawn() -> void:
	var node: SoldiersNode = (_scene.get_node("SoldiersDisplay") as SoldiersDisplay).node_for(_unit.id)
	for count: int in [6, 5, 1]:
		_unit.count = count
		_show()
		var figures: Array = node.find_children("*", "MeshInstance3D", true, false).filter(
			func(part: MeshInstance3D) -> bool:
				return part.visible and (node.get_node("Figures") as Node3D).is_ancestor_of(part)
		)
		assert_int(figures.size()).is_equal(count)


func test_a_right_click_on_an_enemy_attacks_it() -> void:
	var soldiers: Soldiers = _state.add_soldiers(ENEMY_ID, Vector2(-10, -30))
	var cart := SiteCart.new()
	cart.id = _state.new_id()
	cart.owner_id = ENEMY_ID
	cart.port_id = _state.add_port(ENEMY_ID, Vector2(70, 0)).id
	cart.position = Vector2(30, -20)
	cart.step = SiteCart.Step.OUT
	_state.site_carts[cart.id] = cart
	var ship: Ship = _state.add_ship(ENEMY_ID, Vector2(5, 45))
	_show()
	_click(_unit.position, MOUSE_BUTTON_LEFT)
	for place: Vector2 in [soldiers.position, cart.position, ship.position]:
		_client.orders.clear()
		_click(place, MOUSE_BUTTON_RIGHT)
		assert_int(_client.orders.size()).is_equal(1)
		assert_str(_client.orders[0].type).is_equal(LandCombatSystem.ATTACK)
		assert_vector(_client.orders[0].target).is_equal(place)
		assert_int(_client.orders[0].target_id).is_equal(_unit.id)


func test_the_panel_asks_for_reinforcements_with_their_price() -> void:
	_click(_unit.position, MOUSE_BUTTON_LEFT)
	_show()
	var button: ActionButton = _bar.get_node("%SoldiersPanel/%Refill")
	assert_bool(button.disabled).is_true()
	_unit.count = 4
	_port.stockpile = {Goods.FOOD: 1}
	_show()
	assert_bool(button.disabled).is_false()
	assert_str(button.tooltip_text).contains("Prix : 2 nourriture")
	button.pressed.emit()
	assert_str(_client.orders[0].type).is_equal(LandCombatSystem.REFILL)
	_unit.is_refilling = true
	_show()
	assert_bool(button.disabled).is_true()


func test_the_panel_offers_the_other_weapon_with_its_price_and_level() -> void:
	_click(_unit.position, MOUSE_BUTTON_LEFT)
	_unit.position = BARRACKS + Vector2(20, 0)
	_port.stockpile = {}
	_unit.experience = 5
	_unit.level = 2
	_show()
	var name_label: Label = _bar.get_node("%SoldiersPanel/%SoldiersName")
	assert_str(name_label.text).contains("Arquebuse")
	assert_str((_bar.get_node("%SoldiersPanel/%SoldiersLevel") as Label).text).is_equal("Niveau 2, expérience 5/10")
	var weapons: WeaponChoice = _bar.get_node("%SoldiersPanel/%Weapons")
	assert_object(weapons.button_for(SoldiersWeapon.ARQUEBUS)).is_null()
	var sword: ActionButton = weapons.button_for(SoldiersWeapon.SWORD)
	assert_bool(sword.disabled).is_false()
	assert_str(sword.tooltip_text).not_contains("Prix")
	sword.pressed.emit()
	assert_int(_client.orders.size()).is_equal(1)
	assert_str(_client.orders[0].type).is_equal(WeaponSystem.ORDERS[SoldiersWeapon.SWORD])
	assert_int(_client.orders[0].target_id).is_equal(_unit.id)
	_unit.weapon = SoldiersWeapon.SWORD
	_unit.position = Vector2(60, 14)
	_show()
	assert_str(name_label.text).contains("Épée")
	assert_str(weapons.button_for(SoldiersWeapon.ARQUEBUS).tooltip_text).contains("Approchez-les")


func test_the_weapon_and_level_are_seen_on_the_map() -> void:
	var display: SoldiersDisplay = _scene.get_node("SoldiersDisplay")
	var enemy: Soldiers = _state.add_soldiers(ENEMY_ID, Vector2(-10, -30))
	enemy.level = 3
	for weapon: int in SoldiersWeapon.of_faction(Faction.PIRATE):
		enemy.weapon = weapon
		_show()
		var node: SoldiersNode = display.node_for(enemy.id)
		assert_int(node._figures[0].mesh.get_instance_shader_parameter(&"stance")).is_equal(
			SoldiersDisplay.STANCES[weapon]
		)
		assert_str(SoldiersHover.describe(enemy, _state_view())).contains("Niv. 3")


func test_an_attack_out_of_sight_warns_and_space_goes_there() -> void:
	var score: ScorePanel = _scene.get_node("Interface/ScorePanel")
	var notice: Label = score.get_node("%Notice")
	_alert(Vector2(5, 5))
	assert_bool(notice.visible).is_false()
	assert_bool(_bar.minimap.is_alerting()).is_false()
	var far := Vector2(900, 400)
	_alert(far)
	assert_bool(notice.is_visible_in_tree()).is_true()
	assert_str(notice.text).contains("Votre charrette est attaquée")
	assert_bool(_bar.minimap.is_alerting()).is_true()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_SPACE
	key.pressed = true
	get_viewport().push_input(key, true)
	assert_vector(_camera.center()).is_equal_approx(far, Vector2.ONE)


func test_a_lost_unit_is_seen_falling() -> void:
	var display: SoldiersDisplay = _scene.get_node("SoldiersDisplay")
	_client.event_received.emit(MatchEvent.create(LandCombatSystem.FIRED, {
		"soldiers_id": _unit.id, "from": _unit.position, "to": Vector2(30, 14), "at_ship": false,
		"weapon": SoldiersWeapon.GRENADES, "is_hand_to_hand": false,
	}))
	_state.soldiers.erase(_unit.id)
	_show()
	await await_idle_frame()
	_client.event_received.emit(MatchEvent.create(LandCombatSystem.LOST, {
		"owner_id": PLAYER_ID, "faction": Faction.SPANISH,
		"position": Vector2(20, 14), "count": 2, "weapon": SoldiersWeapon.SWORD,
	}))
	var fallen: Array[Node] = display.find_children("*", "SoldiersNode", true, false)
	assert_int(fallen.size()).is_equal(1)
	assert_int((fallen[0] as SoldiersNode).standing_count()).is_equal(0)


func _alert(place: Vector2) -> void:
	_client.event_received.emit(MatchEvent.create(LandCombatSystem.ALERT, {
		"kind": LandCombatSystem.Kind.CART, "position": place,
	}))


func _recruit_button() -> ActionButton:
	return _actions().button_for(SoldiersSystem.RECRUIT)


func _actions() -> PortActions:
	return _bar.get_node("%PortMenu/%PortActions")


func _is_panel_shown() -> bool:
	return (_bar.get_node("%SoldiersPanel") as Control).is_visible_in_tree()


func _show() -> void:
	_client.view_received.emit(PlayerView.capture(_state, PLAYER_ID))


func _state_view() -> PlayerView:
	return PlayerView.capture(_state, PLAYER_ID)


func _hover(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = _camera.unproject_position(MapSpace.to_scene(point))
	get_viewport().push_input(motion, true)
	await await_idle_frame()
	await await_idle_frame()


func _click(point: Vector2, button: MouseButton, is_double: bool = false) -> void:
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = button
		click.pressed = pressed
		click.double_click = is_double and pressed
		click.position = _camera.unproject_position(MapSpace.to_scene(point))
		get_viewport().push_input(click, true)
