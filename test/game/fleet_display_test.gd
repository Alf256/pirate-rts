extends GdUnitTestSuite

const FRAME: float = 1.0 / 60.0
const SPEED: float = 10.0


## Les vues partent toutes les 50 ms mais arrivent irrégulièrement, et une sur
## dix se perd. Le navire doit garder une vitesse affichée presque constante.
func test_ship_moves_smoothly_with_an_irregular_connection() -> void:
	var fleet: FleetDisplay = auto_free(FleetDisplay.new())
	add_child(fleet)
	fleet.set_process(false)
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var arrivals: Dictionary[int, float] = {}
	for index: int in 200:
		if index % 10 != 9:
			arrivals[index] = index * Simulation.STEP + random.randf_range(0.0, 0.03)

	fleet.show_view(_view_at(0.0))
	arrivals.erase(0)
	var previous: float = 0.0
	for frame: int in 540:
		var clock: float = frame * FRAME
		for index: int in arrivals.keys():
			if arrivals[index] <= clock:
				fleet.show_view(_view_at(index * Simulation.STEP))
				arrivals.erase(index)
		fleet._process(FRAME)
		var shown: float = fleet.node_for(1).position.x
		if frame > 60:
			var speed: float = (shown - previous) / FRAME
			assert_float(speed).is_between(SPEED * 0.8, SPEED * 1.2)
		previous = shown


## La houle berce la coque, sans déplacer le navire sur la carte.
func test_a_ship_at_rest_rocks_on_the_waves() -> void:
	var ship: ShipNode = auto_free(
		(load("res://game/ships/ship_node.tscn") as PackedScene).instantiate()
	)
	add_child(ship)
	ship.set_look(ShipType.FRIGATE, Faction.FRENCH)
	ship.add_sample(0.0, Ship.new())
	var farthest: float = 0.0
	for step: int in 60:
		ship.show_at(step * 0.1)
		farthest = maxf(farthest, absf(ship._model.rotation.x))
		assert_vector(ship.position).is_equal(Vector3.ZERO)
	assert_float(farthest).is_between(ShipNode.ROLL * 0.8, ShipNode.ROLL)


func _view_at(time: float) -> PlayerView:
	var view := PlayerView.new()
	view.player_id = 1
	view.time = time
	view.players[1] = Player.new()
	view.players[1].faction = Faction.FRENCH
	var ship := Ship.new()
	ship.id = 1
	ship.owner_id = 1
	ship.position = Vector2(time * SPEED, 0)
	view.ships[1] = ship
	return view
