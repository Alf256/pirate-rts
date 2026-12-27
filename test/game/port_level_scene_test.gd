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
	combat.setup(func(_point: Vector2) -> float: return 1.0, ports.fire_gun)
	add_child(combat)
	var target := Vector2(40, 10)
	for level: int in range(1, Balance.MAX_LEVEL + 1):
		port.level = level
		ports.show_view(PlayerView.capture(state, 1))
		var gun: Variant = ports.fire_gun(port.id, Building.NONE, 0, target)
		assert_bool(gun != null).is_equal(level >= state.balance.port_gun_level)
		assert_int(port.cannons(state.balance)).is_equal(0 if gun == null else 1)
		if gun == null:
			continue
		combat.show_event(MatchEvent.create(PortCannonSystem.FIRED, {
			"port_id": port.id, "building": Building.NONE, "gun": 0,
			"from": port.position, "to": target,
		}))
		var volley: VolleyEffect = combat.get_child(-1)
		assert_vector(volley._from).is_equal_approx(gun as Vector3, Vector3.ONE * 0.01)
		assert_int(volley._balls.size()).is_equal(1)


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


## Alf : un canon ne tire pas tout seul.
func test_a_gunner_lowers_his_linstock_when_his_cannon_fires() -> void:
	for faction: int in [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]:
		var model: Node3D = auto_free(FactionModels.create(FactionModels.building_scene(Building.TOWER, faction)))
		add_child(model)
		PortCannon.mount(model, faction)
		var cannons: Array[Node] = model.find_children("PortCannon", "", true, false)
		assert_int(cannons.size()).is_equal(1)
		var gunner: Gunner = (cannons[0] as PortCannon)._gunner
		var arm: MeshInstance3D = gunner._parts[0]
		gunner._process(5.0)
		assert_float(arm.get_instance_shader_parameter(&"aim") as float).is_equal(0.0)
		(cannons[0] as PortCannon).fire()
		gunner._process(0.1)
		assert_float(arm.get_instance_shader_parameter(&"strike") as float).is_equal(1.0)
		gunner._process(2.0)
		assert_float(arm.get_instance_shader_parameter(&"aim") as float).is_equal(0.0)
