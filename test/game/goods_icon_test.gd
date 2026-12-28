extends GdUnitTestSuite
## Vérifie les ressources affichées sur les ports et les navires.

const PORT: Vector2 = Vector2(50, 0)


func test_every_goods_has_its_own_icon() -> void:
	for goods: int in Goods.ALL + [Goods.HAPPINESS]:
		var texture: Texture2D = GoodsIcon.TEXTURES[goods]
		assert_object(texture).is_not_null()
		assert_int(GoodsIcon.TEXTURES.values().count(texture)).is_equal(1)


func test_the_port_menu_shows_the_stock_of_what_it_can_harvest(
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
	var menu: PortMenu = auto_free(preload("res://game/ports/port_menu.tscn").instantiate())
	add_child(menu)
	var view: PlayerView = simulation.view_for(1)
	menu.show_view(view)
	menu.select(view.own_ports()[0].id)
	var stock: GoodsCounts = menu.get_node("%PortPanel/%Stock")
	assert_str(stock.text_for(Goods.WOOD)).is_not_empty()
	assert_bool(stock.text_for(Goods.SPICES) != "").is_equal(sees_spices)
	assert_str(stock.text_for(Goods.GOLD)).is_empty()


## Le stock se lit dans le menu : aucune icône ne flotte au-dessus du port.
func test_no_goods_icon_floats_above_a_port() -> void:
	var state := Match.new(Balance.new(), 1000)
	state.add_player(1, Faction.FRENCH)
	var port: Port = state.add_port(1, PORT)
	for goods: int in Goods.ALL:
		port.stockpile[goods] = 2
	var display: PortDisplay = auto_free(PortDisplay.new())
	add_child(display)
	display.setup(SeaMap.open_sea(), func(_point: Vector2) -> float: return 1.0)
	display.show_view(PlayerView.capture(state, 1))
	var node: PortNode = display.node_for(port.id)
	assert_array(node.find_children("*", "Sprite3D", true, false)).is_empty()
	assert_array(node.find_children("*", "Label3D", true, false).filter(
		func(label: Label3D) -> bool: return label.visible
	)).is_empty()


func test_a_ship_shows_its_goods_only_when_loaded() -> void:
	var ship: ShipNode = auto_free(
		(load("res://game/ships/ship_node.tscn") as PackedScene).instantiate()
	)
	add_child(ship)
	var goods: GoodsIcon = ship.get_node("Cargo").find_children("*", "Sprite3D", false, false)[0]
	ship.show_hold([])
	assert_bool(goods.is_visible_in_tree()).is_false()
	ship.show_hold([Goods.RUM])
	assert_bool(goods.is_visible_in_tree()).is_true()
	assert_object(goods.texture).is_same(GoodsIcon.TEXTURES[Goods.RUM])
