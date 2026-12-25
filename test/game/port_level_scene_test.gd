extends GdUnitTestSuite
## Affichage du niveau des ports.

var _balance := Balance.new()


func test_the_level_shows_on_the_port_and_the_stock_limit_follows() -> void:
	var node: PortNode = auto_free(preload("res://game/ports/port_node.tscn").instantiate())
	add_child(node)
	var label: Label3D = node.get_node("Signs/LevelLabel")
	var port := Port.new()
	var limit: int = _balance.stockpile_limit(3)
	port.harvestable = [Goods.GOLD]
	port.stockpile[Goods.GOLD] = limit
	node.show_level(port.level)
	assert_bool(label.visible).is_false()
	port.level = 3
	node.show_level(port.level)
	node.show_stockpile(port, [], port.stockpile_limit(Balance.new()))
	assert_bool(label.visible).is_true()
	assert_str(label.text).contains("3")
	assert_str((node.get_node("Signs/Label") as Label3D).text).contains("plein")
	var stock: StockDisplay = node.get_node("Signs/Stock")
	assert_str(stock.count_for(Goods.GOLD).text).is_equal("%d/%d" % [limit, limit])
	var crates: Array[Node] = node.get_node("Body/Crates").get_children()
	var shown: int = crates.filter(func(crate: Node3D) -> bool: return crate.visible).size()
	assert_int(shown).is_equal(limit)


func test_the_panel_tells_the_level_and_the_last_one() -> void:
	var panel: PortPanel = auto_free(preload("res://game/ports/port_panel.tscn").instantiate())
	add_child(panel)
	var port := Port.new()
	port.id = 5
	port.owner_id = 1
	var view := PlayerView.new()
	view.player_id = 1
	view.players[1] = Player.new()
	view.ports[5] = port
	panel.show_view(view)
	panel.select(5)
	var level: Label = panel.get_node("%Level")
	assert_str(level.text).is_equal("Niveau 1 sur 3")
	port.level = 3
	panel.show_view(view)
	assert_str(level.text).contains("maximum")
