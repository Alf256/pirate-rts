extends GdUnitTestSuite
## Vérifie la marchandise affichée sur les ports et les navires.


func test_only_a_merchant_owner_sees_goods_on_the_port(
	faction: int, visible: bool,
	_test_parameters := [
		[Faction.ENGLISH, true], [Faction.FRENCH, true],
		[Faction.SPANISH, true], [Faction.PIRATE, false],
	]
) -> void:
	var simulation := Simulation.new(
		MatchConfig.create([faction], [Vector2.ZERO], 1000, SeaMap.open_sea(), [Vector2(50, 0)])
	)
	var display: PortDisplay = auto_free(PortDisplay.new())
	add_child(display)
	var view: PlayerView = simulation.view_for(1)
	display.show_view(view)
	var goods: GoodsIcon = _goods_in(display.node_for(view.own_ports()[0].id))
	assert_bool(goods.visible).is_equal(visible)
	assert_bool(goods.texture == GoodsIcon.TEXTURES.get(faction)).is_true()


func test_a_ship_shows_its_goods_only_when_loaded() -> void:
	var ship: ShipNode = auto_free(
		(load("res://game/ships/ship_node.tscn") as PackedScene).instantiate()
	)
	add_child(ship)
	ship.set_faction(Faction.SPANISH)
	var goods: GoodsIcon = _goods_in(ship.get_node("Cargo"))
	assert_bool(goods.is_visible_in_tree()).is_false()
	ship.show_cargo(true)
	assert_bool(goods.is_visible_in_tree()).is_true()
	assert_object(goods.texture).is_same(GoodsIcon.TEXTURES[Faction.SPANISH])
	ship.set_faction(Faction.PIRATE)
	assert_object(goods.texture).is_null()


func _goods_in(node: Node) -> GoodsIcon:
	return node.find_children("*", "Sprite3D", false, false)[0]
