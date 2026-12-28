extends GdUnitTestSuite
## Le poste des coureurs des bois, dans la clôture d'un camp de trappeurs français.

const CAMP: Vector2 = Vector2(45, 0)

var _state: Match
var _map: SeaMap
var _display: DepositDisplay
var _port: Port


func before_test() -> void:
	_map = SeaMap.open_sea()
	_map.deposits = [Deposit.create(Goods.FURS, CAMP)]
	_state = Match.new(Balance.new(), 1000, _map)
	_state.add_player(1, Faction.FRENCH)
	_port = _state.add_port(1, Vector2.ZERO)
	_port.opened = [Goods.FURS]
	_display = auto_free(DepositDisplay.new())
	add_child(_display)
	_display.show_deposits(_map, func(_point: Vector2) -> float: return 0.0)


func test_the_post_rises_in_the_fence_then_grows_with_its_level() -> void:
	_show()
	assert_object(_camp().mill()).is_null()
	assert_object(_camp().wide_fence()).is_null()
	var site: Worksite = TestMaps.start_works(_state, _port, Worksite.Kind.EXTENSION, CAMP)
	site.goods = Goods.FURS
	site.extension = FarmExtension.RUNNERS
	_show()
	assert_object(_camp().mill().site()).is_not_null()
	assert_object(_camp().wide_fence()).is_not_null()
	_state.worksites.erase(site.id)
	for level: int in range(1, Balance.MAX_LEVEL + 1):
		_port.runners_level = level
		_show()
		assert_int(_camp().mill().level()).is_equal(level)


func test_the_trappers_stay_out_at_night() -> void:
	_show()
	_state.time = _state.balance.day_duration + _state.balance.twilight_duration
	_port.runners_level = 1
	_show()
	assert_bool(_camp().workers().is_homeward()).is_false()
	_port.runners_level = 0
	_show()
	assert_bool(_camp().workers().is_homeward()).is_true()


func test_a_shot_smokes_at_the_tower() -> void:
	_port.runners_level = 4
	_show()
	var post: YardExtensionNode = _camp().mill()
	var quiet: int = post.get_child_count()
	_display.show_event(MatchEvent.create(WatchtowerSystem.FIRED, {
		"port_id": _port.id, "from": CAMP, "to": CAMP + Vector2(10, 0),
	}))
	assert_int(post.get_child_count()).is_equal(quiet + 2)


func test_the_menu_tells_the_night_and_the_tower() -> void:
	var tip: String = ExploitationActions.extend(
		PlayerView.capture(_state, 1), _port, Goods.FURS, -1, FarmExtension.RUNNERS
	).effect
	assert_str(tip).contains("Niveau 1 : le camp travaille la nuit, à 20 % de sa vitesse")
	assert_str(tip).not_contains("guérite")
	_port.runners_level = 3
	tip = ExploitationActions.extend(
		PlayerView.capture(_state, 1), _port, Goods.FURS, -1, FarmExtension.RUNNERS
	).effect
	assert_str(tip).contains("à 80 % de sa vitesse, et sa guérite tire sur les soldats ennemis")


func _show() -> void:
	_display.show_view(PlayerView.capture(_state, 1))


func _camp() -> DepositNode:
	return _display.node_for(_map.deposits[0])
