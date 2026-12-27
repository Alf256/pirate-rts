extends GdUnitTestSuite
## Réactions à la tempête : le vent, les navires qui tanguent et les lanternes. Les
## formes que prennent toiles, plantes et personnages se jugent à l'image.

const PLAYER_ID: int = 1
const ENEMY_ID: int = 2


func test_the_wind_blows_inside_the_storm_and_rises_smoothly() -> void:
	var storm: Storm = _storm(Vector2.ZERO)
	storm.strength = 0.8
	storm.lobes = Vector4(0.1, 0.0, 0.0, 0.05)
	assert_float(StormWind.strength_at([storm], Vector2(0, 5))).is_equal_approx(0.8, 0.001)
	assert_float(StormWind.strength_at([storm], Vector2(200, 0))).is_equal(0.0)
	assert_float(StormWind.strength_at([], Vector2.ZERO)).is_equal(0.0)
	var last: float = 0.0
	for x: int in range(-200, 1):
		var force: float = StormWind.strength_at([storm], Vector2(x, 0))
		assert_float(absf(force - last)).is_less(0.08)
		assert_bool(force == 0.0 or storm.covers(Vector2(x, 0))).is_true()
		last = force


func test_under_two_storms_the_strongest_counts() -> void:
	var weak: Storm = _storm(Vector2.ZERO)
	weak.strength = 0.3
	var strong: Storm = _storm(Vector2(10, 0))
	assert_float(StormWind.strength_at([weak, strong], Vector2.ZERO)).is_equal_approx(1.0, 0.001)


func test_the_wind_goes_where_the_storm_goes_and_stops_with_it() -> void:
	var state: Match = _match()
	state.add_ship(PLAYER_ID, Vector2(300, 200))
	state.storms[1] = _storm(Vector2(300, 200))
	state.storms[1].velocity = Vector2(0, 4)
	var display: StormDisplay = auto_free(StormDisplay.new())
	add_child(display)
	display.show_view(PlayerView.capture(state, PLAYER_ID))
	# Elle vient d'apparaître : le vent se lève avec elle.
	assert_float(display.gales()[0].zone.w).is_less(0.1)
	await await_millis(int(StormNode.FADE_TIME * 1000.0) + 300)
	var gale: StormWind.Gale = display.gales()[0]
	assert_float(gale.zone.w).is_equal_approx(1.0, 0.01)
	assert_float(gale.zone.z).is_equal_approx(100.0, 0.1)
	assert_float(gale.zone.y).is_between(200.0, 212.0)
	assert_float(gale.way.distance_to(Vector2(0, 1))).is_less(0.01)
	state.storms.clear()
	display.show_view(PlayerView.capture(state, PLAYER_ID))
	assert_array(display.gales()).is_empty()


## Une matière qui n'écoute pas le vent resterait immobile dans la tempête.
func test_everything_that_should_move_listens_to_the_wind() -> void:
	var shaders: Dictionary[String, Shader] = FactionModels.PEOPLE.duplicate()
	for material: String in ["cloth", "foliage", "atlas"]:
		shaders[material] = (FactionModels.MATERIALS[material] as ShaderMaterial).shader
	for material: String in shaders:
		var shader: Shader = shaders[material]
		assert_str(shader.code + _included(shader.code)).override_failure_message(
			"%s n'écoute pas le vent" % material
		).contains("wind.gdshaderinc")


func test_a_ship_pitches_harder_in_a_storm_and_changes_without_a_jump() -> void:
	var state: Match = _match()
	var ship: Ship = state.add_ship(PLAYER_ID, Vector2.ZERO)
	var fleet: FleetDisplay = auto_free(FleetDisplay.new())
	add_child(fleet)
	fleet.set_process(false)
	fleet.show_view(PlayerView.capture(state, PLAYER_ID))
	var node: ShipNode = fleet.node_for(ship.id)
	var time: float = 0.0
	var calm: Vector2 = _rock(node, time, 12.0)
	time += 12.0
	state.storms[1] = _storm(Vector2.ZERO)
	fleet.show_view(PlayerView.capture(state, PLAYER_ID))
	var rising: Vector2 = _rock(node, time, 6.0)
	time += 6.0
	var gale: Vector2 = _rock(node, time, 12.0)
	time += 12.0
	state.storms.clear()
	fleet.show_view(PlayerView.capture(state, PLAYER_ID))
	var falling: Vector2 = _rock(node, time, 6.0)
	time += 6.0
	var after: Vector2 = _rock(node, time, 12.0)
	assert_float(gale.x).is_greater(calm.x * 3.0)
	assert_float(after.x).is_equal_approx(calm.x, calm.x * 0.1)
	# Aucune image ne saute plus loin que le balancement en pleine tempête.
	for part: Vector2 in [rising, falling]:
		assert_float(part.y).is_less_equal(gale.y * 1.2)


func test_a_ship_hidden_by_the_fog_stays_hidden_in_a_storm() -> void:
	var state: Match = _match()
	state.add_ship(PLAYER_ID, Vector2.ZERO)
	var hidden: Ship = state.add_ship(ENEMY_ID, Vector2(1500, 0))
	state.storms[1] = _storm(hidden.position)
	var fleet: FleetDisplay = auto_free(FleetDisplay.new())
	add_child(fleet)
	fleet.show_view(PlayerView.capture(state, PLAYER_ID))
	assert_object(fleet.node_for(hidden.id)).is_null()


func test_ports_houses_and_ships_carry_lanterns_to_light() -> void:
	var looks: Dictionary[PackedScene, float] = {}
	for faction: int in [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]:
		looks[FactionModels.PORTS[faction]] = ModelScale.PORT
	looks[FactionModels.BUILDINGS[Building.TAVERN][Faction.PIRATE]] = ModelScale.BUILDING
	looks[ShipModels.SCENES[ShipModels.Look.GALLEON]] = ModelScale.SHIP
	for scene: PackedScene in looks:
		var model: Node3D = auto_free(FactionModels.create(scene))
		LanternGlow.light(model, looks[scene])
		var glows: Array[Node] = model.find_children("*", "MeshInstance3D", true, false).filter(
			func(part: Node) -> bool: return part is LanternGlow
		)
		assert_int(glows.size()).override_failure_message(
			"%s n'a pas de lanterne" % scene.resource_path
		).is_greater(0)


func _match() -> Match:
	var state := Match.new(Balance.new(), 1000)
	state.add_player(PLAYER_ID, Faction.FRENCH)
	state.add_player(ENEMY_ID, Faction.PIRATE)
	return state


func _storm(place: Vector2) -> Storm:
	var storm := Storm.new()
	storm.id = 1
	storm.position = place
	storm.radius = 100.0
	return storm


## Plus grande inclinaison, puis plus grand écart entre deux images.
func _rock(node: ShipNode, from: float, seconds: float) -> Vector2:
	var result := Vector2.ZERO
	var last: Vector3 = node._model.rotation
	for step: int in roundi(seconds * 60.0):
		node.show_at(from + step / 60.0)
		var tilt: Vector3 = node._model.rotation
		result = Vector2(maxf(result.x, tilt.length()), maxf(result.y, tilt.distance_to(last)))
		last = tilt
	return result


func _included(code: String) -> String:
	var found: String = ""
	for part: String in code.split("#include \"").slice(1):
		var include: String = (load(part.get_slice("\"", 0)) as ShaderInclude).code
		found += include + _included(include)
	return found
