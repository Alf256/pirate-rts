extends GdUnitTestSuite
## Vérifie l'affichage des gisements.

const LAND: PackedVector2Array = [
	Vector2(-80, -80), Vector2(80, -80), Vector2(80, 80), Vector2(-80, 80),
]


func test_every_goods_has_its_own_look_and_name() -> void:
	var names: Array[String] = []
	assert_array(DepositNode.MODELS.keys()).not_contains([Goods.WOOD])
	for goods: int in DepositNode.MODELS:
		assert_int(DepositNode.MODELS.values().count(DepositNode.MODELS[goods])).is_equal(1)
		assert_array(names).not_contains([GoodsNames.NAMES[goods]])
		names.append(GoodsNames.NAMES[goods])


func test_only_the_selected_port_shows_its_deposits() -> void:
	var reach: float = Balance.new().harvest_range
	var near := Deposit.create(Goods.FOOD, Vector2(reach - 1.0, 0))
	var far := Deposit.create(Goods.GOLD, Vector2(reach + 1.0, 0))
	var map := SeaMap.open_sea()
	map.deposits = [near, far]
	var view: PlayerView = Simulation.new(
		MatchConfig.create([Faction.FRENCH], [Vector2.ZERO], 1000, map)
	).view_for(1)
	var display: DepositDisplay = auto_free(DepositDisplay.new())
	add_child(display)
	display.show_deposits(map, func(_point: Vector2) -> float: return 0.0)
	display.show_view(view)
	assert_bool(_is_marked(display, near)).is_false()
	display.show_selected(view.own_ports()[0].id)
	assert_bool(_is_marked(display, near)).is_true()
	assert_bool(_is_marked(display, far)).is_false()
	display.show_selected(0)
	assert_bool(_is_marked(display, near)).is_false()


func test_the_ground_is_flat_and_clear_around_a_deposit() -> void:
	var deposit := Vector2(20, 10)
	var map := SeaMap.new()
	map.bounds = Rect2(-200, -200, 400, 400)
	map.islands = [LAND]
	map.deposits = [Deposit.create(Goods.FOOD, deposit)]
	var island: Relief = map.reliefs()[0]
	var level: float = island.height_at(deposit)
	assert_float(level).is_between(1.0, Relief.MAX_TERRACE_HEIGHT)
	for angle: float in [0.0, 1.5, 3.0, 4.5]:
		assert_float(island.height_at(deposit + Vector2.from_angle(angle) * 4.0)).is_equal_approx(
			level, 0.1
		)
	assert_array(Array(map.forest().near(deposit, Forest.DEPOSIT_CLEARING))).is_empty()
	assert_array(Array(map.forest().near(deposit, 30.0))).is_not_empty()


func _is_marked(display: DepositDisplay, deposit: Deposit) -> bool:
	return (display.node_for(deposit).get_node("Label") as Label3D).visible
