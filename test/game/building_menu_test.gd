extends GdUnitTestSuite
## Un clic sur un bâtiment, une exploitation ou un chantier ouvre son menu en cercle.

const PLAYER_ID: int = 1
const ENEMY_ID: int = 2
const FIELD: Vector2 = Vector2(30, -18)
const ENEMY_PORT: Vector2 = Vector2(140, 0)
const ENEMY_FIELD: Vector2 = Vector2(112, 18)
const SAWMILL_PLACE: Vector2 = Vector2(-24, 14)
const HUT_PLACE: Vector2 = Vector2(-45, 20)
const DISTILLERY_PLACE: Vector2 = Vector2(-26, -14)
const EMPTY_GROUND: Vector2 = Vector2(-20, -40)

var _map: SeaMap
var _state: Match
var _client: RecordingClient
var _scene: MatchScene
var _menu: BuildingMenu
var _port: Port
## Extensions dont le menu fait choisir la place.
var _wanted: Array[Order] = []


class RecordingClient:
	extends MatchClient
	var orders: Array[Order] = []

	func send_order(order: Order) -> void:
		orders.append(order)


func before_test() -> void:
	_map = SeaMap.open_sea()
	_map.deposits = [
		Deposit.create(Goods.FOOD, FIELD), Deposit.create(Goods.FOOD, ENEMY_FIELD),
	]
	_state = Match.new(Balance.new(), 1000, _map)
	_state.add_player(PLAYER_ID, Faction.FRENCH).skills.assign([&"school", &"indigo_works"])
	_state.add_player(ENEMY_ID, Faction.SPANISH)
	_port = _state.add_port(PLAYER_ID, Vector2.ZERO)
	_port.opened = [Goods.FOOD]
	_port.add_building(Building.SAWMILL, SAWMILL_PLACE)
	_port.stockpile = {Goods.WOOD: 9, Goods.FOOD: 9}
	_port.reserve_levels[Goods.FOOD] = 2
	_port.building_reserves[0] = 2
	_hire(FIELD, Building.NONE, Goods.FOOD, 1)
	_hire(SAWMILL_PLACE, Building.SAWMILL, Goods.WOOD, 2)
	_state.add_port(ENEMY_ID, ENEMY_PORT).opened = [Goods.FOOD]
	_client = auto_free(RecordingClient.new())
	_scene = TestMatchScene.create()
	_scene.setup(_client, _map)
	add_child(auto_free(_scene))
	_show()
	await await_idle_frame()
	_menu = _scene.get_node("Interface/ControlBar/%BuildingMenu")
	_wanted.clear()
	_menu.extension_wanted.connect(func(order: Order) -> void: _wanted.append(order))


func test_a_click_on_the_field_or_its_house_opens_the_menu() -> void:
	for place: Vector2 in [FIELD, _map.farmhouse_place(_map.deposits[0])]:
		_click(place)
		assert_bool(_menu.visible).is_true()
		assert_str(_text("BuildingTitle")).is_equal("Ferme")
		assert_str(_text("BuildingLevel")).is_equal("Cabane, niveau 1 sur 5")
		assert_str(_text("BuildingEffect")).is_equal("1 nourriture toutes les 4:00\nGrenier : 1 sur 2")
		# Le menu suit la caméra avant le clic suivant, sinon il le reçoit.
		(_scene.get_node("MatchCamera") as MatchCamera).look_at_map(EMPTY_GROUND)
		await await_idle_frame()
		_click(EMPTY_GROUND)
		assert_bool(_menu.visible).is_false()


func test_an_exploitation_stopped_by_the_night_says_so() -> void:
	_click(FIELD)
	_state.time = _state.balance.day_duration + _state.balance.twilight_duration
	_show()
	assert_str(_text("BuildingEffect")).is_equal(
		"Arrêt de nuit, reprise dans 4:00\nGrenier : 1 sur 2"
	)


func test_the_house_is_improved_from_there() -> void:
	_click(FIELD)
	var button: ActionButton = _menu.button_for(ExploitationActions.UPGRADE)
	assert_str(button.tooltip_text).contains("Ferme niv. 2").contains(
		"Chaumière : 1 nourriture toutes les 3:29"
	).contains("Aujourd'hui, cabane").contains("Prix : 3 bois, 1 nourriture")
	button.pressed.emit()
	assert_str(_client.orders[0].type).is_equal(UpgradeSystem.UPGRADE_EXPLOITATION)
	assert_int(_client.orders[0].goods).is_equal(Goods.FOOD)
	TestMaps.start_works(_state, _port, Worksite.Kind.UPGRADE, FIELD).goods = Goods.FOOD
	_show()
	assert_bool(button.disabled).is_true()
	assert_str(button.tooltip_text).contains(PortActions.UNDER_WAY)
	_state.worksites.clear()
	_port.opened_levels[Goods.FOOD] = 5
	_show()
	assert_str(_text("BuildingLevel")).is_equal("Manoir agricole, niveau 5 sur 5")
	assert_str(button.tooltip_text).contains("Niveau maximum")


func test_the_reserve_and_the_mill_are_built_from_there() -> void:
	_port.reserve_levels.clear()
	_show()
	_click(FIELD)
	assert_str(_text("BuildingEffect")).is_equal("1 nourriture toutes les 4:00")
	for type: StringName in [FarmExtensionSystem.EXTEND_MILL, FarmExtensionSystem.EXTEND_RESERVE]:
		_menu.button_for(type).pressed.emit()
		assert_str(_wanted[-1].type).is_equal(type)
		assert_int(_wanted[-1].goods).is_equal(Goods.FOOD)
		# Rien n'est commandé tant que sa place n'est pas choisie.
		assert_array(_client.orders).is_empty()
		_extending().stop()
		_click(FIELD)
	_port.mill_level = 5
	_show()
	assert_str(_text("BuildingEffect")).is_equal("1 nourriture toutes les 2:40")
	_click(SAWMILL_PLACE)
	assert_object(_menu.button_for(FarmExtensionSystem.EXTEND_MILL)).is_null()
	_client.orders.clear()
	_menu.button_for(FarmExtensionSystem.EXTEND_RESERVE).pressed.emit()
	assert_vector(_client.orders[0].target).is_equal(SAWMILL_PLACE)


## Le menu dit ce qu'elle apporte, et qu'il faut d'abord un moulin.
func test_the_bakery_asks_for_a_mill_first() -> void:
	_click(FIELD)
	var button: ActionButton = _menu.button_for(FarmExtensionSystem.EXTEND_BAKERY)
	assert_str(button.tooltip_text).contains("Il faut d'abord bâtir un moulin")
	assert_str(button.tooltip_text).contains(
		"chantiers de la colonie 5 % plus rapides, soldats 2 % moins chers"
	)
	assert_bool(button.disabled).is_true()
	_port.mill_level = 1
	_show()
	_menu.button_for(FarmExtensionSystem.EXTEND_BAKERY).pressed.emit()
	assert_str(_wanted[-1].type).is_equal(FarmExtensionSystem.EXTEND_BAKERY)


## Les Français n'ont ni scie à eau ni pépinière : leur scierie a la réserve et la charpenterie fine.
func test_a_french_sawmill_has_a_reserve_and_a_carpentry_but_no_water_saw_nor_nursery() -> void:
	_click(SAWMILL_PLACE)
	for type: StringName in [FarmExtensionSystem.EXTEND_SAW, FarmExtensionSystem.EXTEND_NURSERY]:
		assert_object(_menu.button_for(type)).is_null()
	for type: StringName in [FarmExtensionSystem.EXTEND_RESERVE, FarmExtensionSystem.EXTEND_CARPENTRY]:
		assert_object(_menu.button_for(type)).is_not_null()


func test_a_sawmill_has_its_water_saw_and_its_nursery() -> void:
	_play_as_spanish()
	_click(FIELD)
	assert_object(_menu.button_for(FarmExtensionSystem.EXTEND_SAW)).is_null()
	_click(SAWMILL_PLACE)
	for type: StringName in [FarmExtensionSystem.EXTEND_SAW, FarmExtensionSystem.EXTEND_NURSERY]:
		_menu.button_for(type).pressed.emit()
		assert_str(_wanted[-1].type).is_equal(type)
		assert_vector(_wanted[-1].target).is_equal(SAWMILL_PLACE)
		_extending().stop()
		_click(SAWMILL_PLACE)
	assert_str(_menu.button_for(FarmExtensionSystem.EXTEND_NURSERY).tooltip_text).contains(
		"les arbres repoussent 20 % plus vite"
	)
	assert_str(_text("BuildingEffect")).contains("1 bois toutes les 2:00")
	_port.building_saws[0] = 5
	_port.building_nurseries[0] = 1
	_show()
	assert_str(_text("BuildingEffect")).contains("1 bois toutes les 1:20")
	var sawmill: Node3D = (_scene.get_node("PortDisplay") as PortDisplay).node_for(_port.id).model_at(0)
	assert_bool(sawmill.has_node("WaterSaw5")).is_true()
	assert_bool(sawmill.has_node("Nursery1")).is_true()
	assert_bool(sawmill.has_node(PortNode.WIDE_FENCE)).is_true()


## Seule la scierie d'un Français a une charpenterie fine.
func test_a_sawmill_has_a_carpentry_and_nothing_else_does() -> void:
	_show()
	_click(FIELD)
	assert_object(_menu.button_for(FarmExtensionSystem.EXTEND_CARPENTRY)).is_null()
	_click(SAWMILL_PLACE)
	_menu.button_for(FarmExtensionSystem.EXTEND_CARPENTRY).pressed.emit()
	assert_str(_wanted[-1].type).is_equal(FarmExtensionSystem.EXTEND_CARPENTRY)
	assert_vector(_wanted[-1].target).is_equal(SAWMILL_PLACE)
	_extending().stop()
	_port.building_carpentries[0] = 2
	_show()
	_click(SAWMILL_PLACE)
	var tip: String = _menu.button_for(FarmExtensionSystem.EXTEND_CARPENTRY).tooltip_text
	assert_str(tip).contains("Niveau 3 : les bâtiments de la colonie encaissent 15 % de plus")
	assert_str(tip).contains("Aujourd'hui, les bâtiments de la colonie encaissent 10 % de plus")
	var sawmill: Node3D = (_scene.get_node("PortDisplay") as PortDisplay).node_for(_port.id).model_at(0)
	assert_bool(sawmill.has_node("%s2" % PortNode.CARPENTRY)).is_true()


## Seule la cabane de pêcheur d'un Français a une école des mousses.
func test_a_fishing_hut_has_a_school_and_nothing_else_does() -> void:
	_port.add_building(Building.FISHING_HUT, HUT_PLACE)
	_show()
	for place: Vector2 in [FIELD, SAWMILL_PLACE]:
		_click(place)
		assert_object(_menu.button_for(FarmExtensionSystem.EXTEND_SCHOOL)).is_null()
	_click(HUT_PLACE)
	_menu.button_for(FarmExtensionSystem.EXTEND_SCHOOL).pressed.emit()
	assert_str(_wanted[-1].type).is_equal(FarmExtensionSystem.EXTEND_SCHOOL)
	assert_vector(_wanted[-1].target).is_equal(HUT_PLACE)
	_extending().stop()
	# Sans la compétence, le menu ne la propose pas.
	var player: Player = _state.players[PLAYER_ID]
	player.skills.clear()
	_show()
	_click(HUT_PLACE)
	assert_object(_menu.button_for(FarmExtensionSystem.EXTEND_SCHOOL)).is_null()
	# Prise avec sa colonie, elle reste au menu, qui dit ce qui manque pour l'améliorer.
	_port.building_schools[1] = 2
	_show()
	_click(HUT_PLACE)
	assert_bool(_menu.button_for(FarmExtensionSystem.EXTEND_SCHOOL).disabled).is_true()
	player.skills.assign([&"school", &"indigo_works"])
	_show()
	_click(HUT_PLACE)
	var tip: String = _menu.button_for(FarmExtensionSystem.EXTEND_SCHOOL).tooltip_text
	assert_str(tip).contains("Niveau 3 : les navires lancés par la colonie ont 2 points d'expérience")
	assert_str(tip).contains("Aujourd'hui, les navires lancés par la colonie ont 1 point d'expérience")
	var hut: Node3D = (_scene.get_node("PortDisplay") as PortDisplay).node_for(_port.id).model_at(1)
	assert_bool(hut.has_node("%s2" % PortNode.SCHOOL)).is_true()


## Le joueur pose l'extension comme un bâtiment : l'aperçu suit le pointeur et dit si elle tient.
func test_an_extension_is_placed_by_hand_from_the_menu() -> void:
	_play_as_spanish()
	_click(SAWMILL_PLACE)
	_menu.button_for(FarmExtensionSystem.EXTEND_SAW).pressed.emit()
	assert_bool(_extending().visible).is_true()
	assert_bool(_menu.visible).is_false()
	# La clôture s'agrandit sous la souris, et reprend sa taille si elle s'éloigne.
	var sawmill: Node3D = (_scene.get_node("PortDisplay") as PortDisplay).node_for(_port.id).model_at(0)
	var fence: Node3D = sawmill.get_node(PortNode.WIDE_FENCE)
	var wide: FarmFence = _extending()._fence
	_extending().set_process(false)
	for gap: Vector2 in [Vector2(-8, 0), Vector2(8, 0)]:
		_hover(SAWMILL_PLACE + gap)
		assert_bool(wide.visible).is_true()
		assert_bool(fence.visible).is_false()
	_hover(SAWMILL_PLACE + Vector2(-20, 0))
	assert_bool(wide.visible).is_false()
	assert_bool(fence.visible).is_true()
	# Sur la halle, elle est refusée et l'aperçu reste.
	_point(SAWMILL_PLACE)
	assert_array(_client.orders).is_empty()
	assert_bool(_extending().visible).is_true()
	var place: Vector2 = SAWMILL_PLACE + Vector2(-9, 0)
	_point(place)
	assert_int(_client.orders.size()).is_equal(1)
	assert_bool(_extending().visible).is_false()
	assert_bool(fence.visible).is_true()
	var spot: ExtensionSpot = ExtensionSpot.from_text(
		_client.orders[0].text, FarmExtension.WATER_SAW, SAWMILL_PLACE
	)
	assert_vector(spot.place).is_equal_approx(place, Vector2.ONE * 0.2)
	# Améliorer ne demande plus de place.
	_client.orders.clear()
	_port.building_saws[0] = 1
	_show()
	_click(SAWMILL_PLACE)
	_menu.button_for(FarmExtensionSystem.EXTEND_SAW).pressed.emit()
	assert_int(_client.orders.size()).is_equal(1)
	assert_bool(_extending().visible).is_false()


func _play_as_spanish() -> void:
	_state.players[PLAYER_ID].faction = Faction.SPANISH
	_show()


func test_a_sawmill_opens_the_same_menu_with_its_repair() -> void:
	_click(SAWMILL_PLACE)
	assert_str(_text("BuildingTitle")).is_equal("Scierie")
	assert_str(_text("BuildingEffect")).contains("Réserve : 2 sur 2")
	assert_object(_menu.button_for(BuildingActions.REPAIRS[Building.SAWMILL])).is_null()
	_menu.button_for(ExploitationActions.UPGRADE).pressed.emit()
	assert_str(_client.orders[0].type).is_equal(UpgradeSystem.UPGRADE_BUILDING)
	assert_vector(_client.orders[0].target).is_equal(SAWMILL_PLACE)
	_port.building_damage[0] = 20.0
	_show()
	assert_object(_menu.button_for(BuildingActions.REPAIRS[Building.SAWMILL])).is_not_null()
	_port.remove_building(0)
	_show()
	assert_bool(_menu.visible).is_false()


func test_a_tower_shows_the_arc_of_each_gun_and_of_the_next_one() -> void:
	var arcs: TowerArcs = _scene._tower_arcs
	_click(SAWMILL_PLACE)
	assert_bool(arcs.visible).is_false()
	_port.remove_building(0)
	var site: Worksite = TestMaps.start_works(
		_state, _port, Worksite.Kind.BUILDING, DISTILLERY_PLACE, Building.TOWER
	)
	_show()
	_click(DISTILLERY_PLACE)
	assert_array([_arcs(arcs._guns), _arcs(arcs._coming)]).is_equal([0, 1])
	_state.worksites.erase(site.id)
	_port.add_building(Building.TOWER, DISTILLERY_PLACE, 3)
	for level: int in range(1, Balance.MAX_LEVEL + 1):
		_port.building_levels[0] = level
		_show()
		assert_bool(arcs.visible).is_true()
		assert_int(_arcs(arcs._guns)).is_equal(_state.balance.tower_cannons[level - 1])
		assert_int(_arcs(arcs._coming)).is_equal(int(level < Balance.MAX_LEVEL))
	_menu.close()
	assert_bool(arcs.visible).is_false()


func test_an_enemy_exploitation_has_no_menu_but_shows_its_level() -> void:
	var enemy: Port = _state.ports_of(ENEMY_ID)[0]
	enemy.opened_levels[Goods.FOOD] = 4
	_show()
	_click(ENEMY_FIELD)
	assert_bool(_menu.visible).is_false()
	var deposits: DepositDisplay = _scene.get_node("DepositDisplay")
	assert_int(deposits.node_for(_map.deposits[1]).house().level()).is_equal(4)
	assert_int(deposits.node_for(_map.deposits[0]).house().level()).is_equal(1)


func test_only_one_menu_is_open_at_a_time() -> void:
	var port_menu: PortMenu = _scene.get_node("Interface/ControlBar/%PortMenu")
	_click(FIELD)
	_click(Vector2.ZERO)
	assert_bool(_menu.visible).is_false()
	assert_bool(port_menu.visible).is_true()
	_click(FIELD)
	assert_bool(_menu.visible).is_true()
	assert_bool(port_menu.visible).is_false()


func test_a_click_on_a_building_opens_its_menu_and_improves_it() -> void:
	_port.add_building(Building.DISTILLERY, DISTILLERY_PLACE)
	_port.stockpile = {Goods.WOOD: 3, Goods.STONE: 2}
	_show()
	_click(DISTILLERY_PLACE)
	assert_str(_text("BuildingTitle")).is_equal("Distillerie")
	assert_str(_text("BuildingLevel")).is_equal("Niveau 1 sur 5")
	assert_str(_text("BuildingEffect")).contains("1 rhum")
	assert_str(_text("BuildingWorks")).is_equal("Rhum : manque 2 nourriture")
	_menu.button_for(BuildingActions.UPGRADES[Building.DISTILLERY]).pressed.emit()
	assert_str(_client.orders[0].type).is_equal(UpgradeSystem.UPGRADE_BUILDING)
	assert_vector(_client.orders[0].target).is_equal(DISTILLERY_PLACE)


func test_a_workshop_stops_and_starts_from_its_menu() -> void:
	_port.add_building(Building.DISTILLERY, DISTILLERY_PLACE)
	_show()
	_click(DISTILLERY_PLACE)
	_menu.button_for(BuildingActions.SWITCH).pressed.emit()
	_port.paused_products = [Goods.RUM]
	_show()
	assert_str(_text("BuildingWorks")).is_equal("Rhum : arrêté")
	_menu.button_for(BuildingActions.SWITCH).pressed.emit()
	assert_array(_client.orders.map(func(order: Order) -> StringName: return order.type)).is_equal(
		[RefiningSystem.PAUSE, RefiningSystem.RESUME]
	)


func test_a_lighthouse_is_turned_off_then_on_from_its_menu() -> void:
	_port.add_building(Building.LIGHTHOUSE, DISTILLERY_PLACE)
	_show()
	_click(DISTILLERY_PLACE)
	var button: ActionButton = _menu.button_for(BuildingActions.SWITCH_LIGHT)
	assert_str(button.tooltip_text).contains("Éteint, il")
	button.pressed.emit()
	_port.is_light_turned_off = true
	_port.is_light_out = true
	_show()
	button = _menu.button_for(BuildingActions.SWITCH_LIGHT)
	assert_str(button.tooltip_text).contains("Allumé, il")
	button.pressed.emit()
	assert_array(_client.orders.map(func(order: Order) -> StringName: return order.type)).is_equal(
		[LightSystem.TURN_OFF, LightSystem.TURN_ON]
	)


func test_a_site_shows_its_progress_then_becomes_the_building() -> void:
	var site: Worksite = TestMaps.start_works(
		_state, _port, Worksite.Kind.BUILDING, DISTILLERY_PLACE, Building.DISTILLERY
	)
	site.price = {Goods.WOOD: 2, Goods.STONE: 1}
	site.brought = {Goods.WOOD: 1}
	site.is_working = true
	site.work_time = 90.0
	site.work_done = 30.0
	_show()
	_click(DISTILLERY_PLACE)
	assert_str(_text("BuildingTitle")).is_equal("Distillerie")
	assert_str(_text("BuildingLevel")).is_equal("En chantier")
	assert_str(_text("BuildingWorks")).contains("1/3 livraisons").contains("À livrer : 1 bois, 1 pierre")
	assert_float((_menu.get_node("%BuildingProgress") as ProgressBar).value).is_equal_approx(0.333, 0.01)
	_state.worksites.clear()
	_port.add_building(Building.DISTILLERY, DISTILLERY_PLACE)
	_show()
	assert_bool(_menu.visible).is_true()
	assert_str(_text("BuildingLevel")).is_equal("Niveau 1 sur 5")
	assert_bool((_menu.get_node("%BuildingProgress") as ProgressBar).visible).is_false()


func test_works_on_a_standing_building_are_read_there() -> void:
	_port.add_building(Building.TOWER, DISTILLERY_PLACE)
	var site: Worksite = TestMaps.start_works(_state, _port, Worksite.Kind.UPGRADE, DISTILLERY_PLACE)
	site.price = {Goods.STONE: 3}
	_show()
	_click(DISTILLERY_PLACE)
	assert_str(_text("BuildingWorks")).contains("Vers le niveau 2").contains("À livrer : 3 pierres")
	assert_bool(_menu.button_for(BuildingActions.UPGRADES[Building.TOWER]).disabled).is_true()


## L'entrepôt et le chantier naval touchent le port, mais s'ouvrent à part.
func test_the_wings_of_the_port_open_apart_from_it() -> void:
	var port_menu: PortMenu = _scene.get_node("Interface/ControlBar/%PortMenu")
	for building: int in [Building.WAREHOUSE, Building.SHIPYARD]:
		_port.add_building(building, PortExtension.place_of(_map, _port.position, building))
	_show()
	for building: int in [Building.WAREHOUSE, Building.SHIPYARD]:
		var wing: PortWing = _map.port_plan(_port.position).wings[building]
		for spot: Vector2 in wing.spine():
			if spot.distance_to(_port.position) < 9.0:
				continue
			_click(spot)
			assert_str(_text("BuildingTitle")).is_equal(Building.NAMES[building])
			assert_bool(_menu.visible).is_true()
			assert_bool(port_menu.visible).is_false()
			_menu.close()
	_click(_port.position)
	assert_bool(port_menu.visible).is_true()
	assert_bool(_menu.visible).is_false()


func test_a_fort_is_improved_from_the_port_menu() -> void:
	var place: Vector2 = PortExtension.place_of(_map, _port.position, Building.FORT)
	_port.add_building(Building.FORT, place)
	_port.stockpile = {Goods.WOOD: 3, Goods.STONE: 2}
	_port.building_damage[-1] = 10.0
	_show()
	_click(place)
	var fort: PortActions = _scene.get_node("Interface/ControlBar/%PortMenu/%PortActions")
	assert_bool(fort.is_visible_in_tree()).is_true()
	assert_bool(_menu.visible).is_false()
	assert_object(fort.button_for(BuildingActions.REPAIRS[Building.FORT])).is_not_null()
	fort.button_for(BuildingActions.UPGRADES[Building.FORT]).pressed.emit()
	assert_str(_client.orders[0].type).is_equal(UpgradeSystem.UPGRADE_BUILDING)


func test_the_hovered_action_comes_to_the_front() -> void:
	_port.add_building(Building.DISTILLERY, DISTILLERY_PLACE)
	_show()
	_click(DISTILLERY_PLACE)
	var button: ActionButton = _menu.button_for(BuildingActions.UPGRADES[Building.DISTILLERY])
	var other: ActionButton = _menu.button_for(BuildingActions.SWITCH)
	button.mouse_entered.emit()
	assert_int(button.z_index).is_greater(other.z_index)
	assert_float(button.scale.x).is_greater(1.0)
	button.mouse_exited.emit()
	assert_int(button.z_index).is_equal(other.z_index)
	assert_vector(button.scale).is_equal(Vector2.ONE)


func test_an_enemy_building_says_nothing() -> void:
	var enemy: Port = _state.ports_of(ENEMY_ID)[0]
	enemy.add_building(Building.TOWER, ENEMY_PORT + Vector2(20, -20))
	TestMaps.start_works(
		_state, enemy, Worksite.Kind.BUILDING, ENEMY_PORT + Vector2(24, 20), Building.DISTILLERY
	)
	_show()
	for place: Vector2 in [Vector2(20, -20), Vector2(24, 20)]:
		_click(ENEMY_PORT + place)
		assert_bool(_menu.visible).is_false()


## La charrette d'une exploitation, avec ce qui l'attend.
func _hire(place: Vector2, building: int, goods: int, stored: int) -> void:
	var cart := FarmCart.new()
	cart.id = _state.new_id()
	cart.owner_id = PLAYER_ID
	cart.port_id = _port.id
	cart.goods = goods
	cart.building = building
	cart.place = place
	cart.position = place
	cart.stored = stored
	_state.farm_carts[cart.id] = cart


func _show() -> void:
	_client.view_received.emit(PlayerView.capture(_state, PLAYER_ID))


func _text(label: String) -> String:
	return (_menu.get_node("%%%s" % label) as Label).text


func _extending() -> ExtensionPlacement:
	return _scene.get_node("ExtensionPlacement")


func _click(place: Vector2) -> void:
	(_scene.get_node("MatchCamera") as MatchCamera).look_at_map(place)
	_point(place)


func _hover(place: Vector2) -> void:
	_extending()._follow((_scene.get_node("MatchCamera") as MatchCamera).unproject_position(
		MapSpace.to_scene(place)
	))


## Un clic sans bouger la caméra.
func _point(place: Vector2) -> void:
	var camera: MatchCamera = _scene.get_node("MatchCamera")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = camera.unproject_position(MapSpace.to_scene(place))
	for is_pressed: bool in [true, false]:
		click.pressed = is_pressed
		get_viewport().push_input(click.duplicate(), true)


## Arcs dessinés : la portée est toujours le premier élément.
func _arcs(guns: GunArcs) -> int:
	return maxi(guns._shown.size() - 1, 0)
