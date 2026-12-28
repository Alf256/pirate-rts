extends GdUnitTestSuite
## Les ouistitis à l'écran : la barre du haut, le menu d'une exploitation, un chantier.

const VIEWER: int = 1

var _state: Match
var _port: Port
var _cart: FarmCart


func before_test() -> void:
	_state = Match.new(Balance.new(), 1000, SeaMap.open_sea())
	_state.add_player(VIEWER, Faction.ISLANDER).troop.count = 4
	_port = _state.add_port(VIEWER, Vector2.ZERO)
	_cart = FarmCart.new()
	_cart.id = _state.new_id()
	_cart.owner_id = VIEWER
	_cart.port_id = _port.id
	_cart.goods = Goods.FOOD
	_state.farm_carts[_cart.id] = _cart


func test_the_top_bar_counts_the_free_and_all() -> void:
	_cart.hands = 1
	_state.add_soldiers(VIEWER, Vector2(20, 0), SoldiersWeapon.MARMOSETS)
	var panel: ScorePanel = auto_free(preload("res://game/score/score_panel.tscn").instantiate())
	add_child(panel)
	panel.show_view(_view())
	var count: TroopCount = panel.get_node("%Troop")
	assert_bool(count.visible).is_true()
	assert_str((count.get_node("Numbers") as Label).text).is_equal("3/6")
	assert_str(count.tooltip_text).contains("Aux exploitations : 1").contains("dresseurs : 2")
	panel.show_event(MatchEvent.create(TroopSystem.NEEDED, {
		"port_name": "Pueblo", "goods": Goods.FOOD, "building": Building.NONE,
	}))
	assert_str((panel.get_node("%Notice") as Label).text).contains("Camp des cueilleurs à Pueblo")


func test_the_menu_gives_and_takes_marmosets() -> void:
	assert_str(ExploitationActions.recall(_view(), _cart).refusal).is_not_empty()
	var action: BarAction = ExploitationActions.assign(_view(), _cart)
	assert_str(action.refusal).is_empty()
	assert_str(action.note).is_equal("0/4")
	assert_str(_describe()).contains("À l'arrêt").contains("4 libres")
	_cart.hands = 4
	assert_str(ExploitationActions.assign(_view(), _cart).refusal).contains("au plus")
	assert_str(ExploitationActions.recall(_view(), _cart).refusal).is_empty()
	assert_str(_describe()).contains("toutes les 2:00").contains("0 libre")


func test_a_camp_tells_its_troop_and_its_wait() -> void:
	_port.harvestable = [Goods.FURS]
	_port.trains_marmosets = true
	_port.opened = [Goods.FURS]
	assert_str(ExploitationActions.describe_training(_view(), _port)).contains(
		"Troupe : 4 sur 8"
	).contains("Il manque 1 nourriture")
	_port.training_time_left = 65.0
	assert_str(ExploitationActions.describe_training(_view(), _port)).contains("Prochain dans 1:05")
	assert_str(ExploitationActions.upgrade(_view(), _port, Goods.FURS).effect).contains(
		"Niveau 2 : 8 ouistitis de plus"
	)


func test_a_worksite_without_marmosets_says_so() -> void:
	var site: Worksite = Worksite.create(Worksite.Kind.BUILDING, Vector2.ZERO, 30.0)
	site.pace = 2.0
	assert_str(WorksitesPanel.progress_of(site)).is_equal("0:15")
	site.pace = 0.0
	assert_str(WorksitesPanel.progress_of(site)).contains("ouistiti libre")


func _describe() -> String:
	return ExploitationActions.describe_hands(_view(), _port, Goods.FOOD, 1, _cart)


func _view() -> PlayerView:
	return PlayerView.capture(_state, VIEWER)
