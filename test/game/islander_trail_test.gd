extends GdUnitTestSuite
## Sentiers d'un village, et ouistitis à la place des charrettes et des ouvriers.

const ISLANDER_ID: int = 1
const FRENCH_ID: int = 2
const PLACE: Vector2 = Vector2(24, 0)

var _simulation: Simulation
var _state: Match
var _scene: MatchScene
var _client: MatchClient


func before_test() -> void:
	var balance := Balance.new()
	balance.storm_count = 0
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.ISLANDER, Faction.FRENCH], [Vector2(0, -300), Vector2(900, -300)],
		1000, SeaMap.open_sea(), [Vector2.ZERO, Vector2(900, 0)]
	), balance)
	_state = _simulation._state
	_client = auto_free(MatchClient.new())
	_scene = preload("res://game/match_scene.tscn").instantiate()
	_scene.setup(_client, SeaMap.open_sea())
	add_child(auto_free(_scene))


func test_a_village_has_trails_and_the_others_paved_roads() -> void:
	var roads: RoadDisplay = _scene.get_node("RoadDisplay")
	_supply(ISLANDER_ID)
	var trail: MeshInstance3D = roads.surface_of(_port(ISLANDER_ID).id)
	assert_object(trail.material_override).is_same(RoadMesh.TRAIL)
	assert_array(_kinds_under(trail)).contains_exactly(["Trailside"])
	_supply(FRENCH_ID)
	var road: MeshInstance3D = roads.surface_of(_port(FRENCH_ID).id)
	assert_object(road.material_override).is_not_same(RoadMesh.TRAIL)
	assert_array(_kinds_under(road)).contains_exactly(["Roadside"])


func test_a_marmoset_carries_what_a_cart_would() -> void:
	var roads: RoadDisplay = _scene.get_node("RoadDisplay")
	for player_id: int in [ISLANDER_ID, FRENCH_ID]:
		_supply(player_id)
		var cart: SiteCart = _state.site_carts_of(_port(player_id))[0]
		var carrier: Carrier = roads.cart_node(cart.id)
		assert_bool(carrier is MarmosetCarrier).is_equal(player_id == ISLANDER_ID)
		assert_int(carrier.carried()).is_equal(cart.carried)
		assert_int(carrier.carried()).is_not_equal(Goods.NONE)
		assert_array(carrier.bodies()).is_not_empty()
		assert_bool(carrier.visible).is_true()


func test_a_marmoset_runs_after_its_place_then_goes_home() -> void:
	var carrier: Carrier = auto_free(Carrier.create(Faction.ISLANDER))
	add_child(carrier)
	carrier.setup(func(_place: Vector2) -> float: return 2.0)
	carrier.set_faction(Faction.ISLANDER)
	carrier.show_state(Vector3.ZERO, Goods.WOOD, false)
	carrier.show_state(MapSpace.to_scene(Vector2(3, 0)), Goods.WOOD, false)
	carrier._process(0.1)
	assert_float(carrier.position.x).is_between(0.5, 2.5)
	assert_float(carrier.position.y).is_equal(2.0)
	var figure: MeshInstance3D = carrier.bodies()[0]
	assert_float(figure.get_instance_shader_parameter(&"walk")).is_greater(0.0)
	assert_float(figure.get_instance_shader_parameter(&"carry")).is_equal(1.0)
	carrier.show_state(MapSpace.to_scene(Vector2(3, 0)), Goods.NONE, true)
	assert_float(figure.get_instance_shader_parameter(&"carry")).is_equal(0.0)
	assert_bool(carrier.visible).is_false()


func test_marmosets_work_in_teams_like_the_others() -> void:
	var model: Node3D = auto_free(FactionModels.create(FactionModels.LABOURERS[Faction.ISLANDER]))
	var figures: Array[Node] = model.find_children("*", "MeshInstance3D", true, false)
	assert_array(figures).has_size(LabourersNode.TEAM)
	for figure: MeshInstance3D in figures:
		for surface: int in figure.mesh.get_surface_count():
			assert_str(
				(figure.get_surface_override_material(surface) as ShaderMaterial).shader.resource_path
			).ends_with("_limbs.gdshader")


func test_the_traveller_of_a_village_is_a_marmoset() -> void:
	for faction: int in [Faction.ISLANDER, Faction.FRENCH]:
		var traveller: Traveller = auto_free(Traveller.new(faction))
		var figure: MeshInstance3D = traveller.get_child(0)
		assert_bool(figure.name.begins_with("labourer")).is_equal(faction == Faction.ISLANDER)


func test_the_words_follow_the_faction() -> void:
	assert_str(Cart.title(Faction.ISLANDER)).is_equal("ouistiti")
	assert_str(Cart.title(Faction.FRENCH, true)).is_equal("charrettes")
	assert_str(WorksitesPanel.carts_text([], Faction.ISLANDER)).is_equal(
		"Ouistitis de chantier : 0 libre, 0 occupé"
	)


## Le port de ce joueur bâtit un grenier ou une tour : ses porteurs partent, et il les voit.
func _supply(player_id: int) -> void:
	var port: Port = _port(player_id)
	var place: Vector2 = port.position + PLACE
	port.stockpile = {Goods.WOOD: 50, Goods.STONE: 50, Goods.FURS: 50, Goods.GOLD: 50}
	var building: int = Building.WAREHOUSE if player_id == ISLANDER_ID else Building.TOWER
	assert_str(_simulation.submit(
		player_id, BuildingSystem.build_order(port.id, building, place)
	)).is_empty()
	_simulation.advance(1.0)
	_client.view_received.emit(_simulation.view_for(player_id))


static func _kinds_under(road: Node) -> Array:
	return road.get_children().map(func(side: Node) -> String:
		return (side.get_script() as Script).get_global_name()
	)


func _port(player_id: int) -> Port:
	return _state.ports_of(player_id)[0]
