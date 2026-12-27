extends GdUnitTestSuite
## Affichage du niveau des ports.

var _balance := Balance.new()


func test_the_level_shows_on_the_port_and_its_crates_follow_the_stock() -> void:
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
	node.show_stockpile(port)
	assert_bool(label.visible).is_true()
	assert_str(label.text).contains("3")
	var crates: Array[Node] = node.get_node("Body/Crates").get_children()
	var shown: int = crates.filter(func(crate: Node3D) -> bool: return crate.visible).size()
	assert_int(shown).is_equal(limit)


func test_from_level_three_a_port_fires_from_its_small_tower() -> void:
	var state := Match.new(Balance.new(), 1000)
	state.add_player(1, Faction.FRENCH)
	var port: Port = state.add_port(1, Vector2.ZERO)
	var ports: PortDisplay = auto_free(PortDisplay.new())
	add_child(ports)
	ports.setup(SeaMap.open_sea(), func(_point: Vector2) -> float: return 1.0)
	var combat: CombatDisplay = auto_free(CombatDisplay.new())
	combat.setup(func(_point: Vector2) -> float: return 1.0, ports.gun_of)
	add_child(combat)
	var target := Vector2(40, 10)
	for level: int in range(1, Balance.MAX_LEVEL + 1):
		port.level = level
		ports.show_view(PlayerView.capture(state, 1))
		assert_bool(ports.gun_of(port.id) != null).is_equal(level >= 3)
		combat.show_event(MatchEvent.create(
			PortCannonSystem.FIRED, {"port_id": port.id, "from": port.battery(), "to": target}
		))
		var from: Vector3 = (combat.get_child(-1) as VolleyEffect)._from
		if level < 3:
			assert_vector(MapSpace.to_map(from)).is_equal(port.position)
		else:
			assert_vector(from).is_equal_approx(ports.gun_of(port.id) as Vector3, Vector3.ONE * 0.01)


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
	assert_str(level.text).is_equal("Niveau 1 sur 5")
	port.level = 5
	panel.show_view(view)
	assert_str(level.text).contains("maximum")
