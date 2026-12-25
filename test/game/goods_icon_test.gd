extends GdUnitTestSuite
## Vérifie les ressources affichées sur les ports et les navires.

const PORT: Vector2 = Vector2(50, 0)


func test_every_goods_has_its_own_icon() -> void:
	for goods: int in Goods.ALL:
		var texture: Texture2D = GoodsIcon.TEXTURES[goods]
		assert_object(texture).is_not_null()
		assert_int(GoodsIcon.TEXTURES.values().count(texture)).is_equal(1)


func test_a_port_shows_the_stock_of_what_its_settlers_can_harvest(
	faction: int, sees_spices: bool,
	_test_parameters := [
		[Faction.ENGLISH, true], [Faction.FRENCH, true],
		[Faction.SPANISH, true], [Faction.PIRATE, false],
	]
) -> void:
	var map: SeaMap = TestMaps.open_sea_with([Goods.WOOD, Goods.SPICES], [PORT])
	var simulation := Simulation.new(
		MatchConfig.create([faction], [Vector2.ZERO], 1000, map, [PORT])
	)
	var display: PortDisplay = auto_free(PortDisplay.new())
	add_child(display)
	display.setup(map, func(_point: Vector2) -> float: return 1.0)
	var view: PlayerView = simulation.view_for(1)
	display.show_view(view)
	var stock: StockDisplay = display.node_for(view.own_ports()[0].id).get_node("Stock")
	assert_object(stock.icon_for(Goods.WOOD)).is_not_null()
	assert_bool(stock.icon_for(Goods.SPICES) != null).is_equal(sees_spices)
	assert_object(stock.icon_for(Goods.GOLD)).is_null()


func test_a_ship_shows_its_goods_only_when_loaded() -> void:
	var ship: ShipNode = auto_free(
		(load("res://game/ships/ship_node.tscn") as PackedScene).instantiate()
	)
	add_child(ship)
	var goods: GoodsIcon = ship.get_node("Cargo").find_children("*", "Sprite3D", false, false)[0]
	ship.show_cargo(Goods.NONE)
	assert_bool(goods.is_visible_in_tree()).is_false()
	ship.show_cargo(Goods.RUM)
	assert_bool(goods.is_visible_in_tree()).is_true()
	assert_object(goods.texture).is_same(GoodsIcon.TEXTURES[Goods.RUM])
