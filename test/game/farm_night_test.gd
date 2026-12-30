extends GdUnitTestSuite
## Au crépuscule, les ouvriers d'une exploitation rentrent dans leur maison ; à l'aurore, ils en
## ressortent.

const STEP: float = 0.25
## Une minute de crépuscule.
const DUSK: int = 240
## Le corps d'un passant, sans ses bras.
const HEIGHT: float = 2.9 * ModelScale.TOWNSFOLK
const GIRTH: float = 0.07 * HEIGHT

var _map: SeaMap = CaribbeanMap.create()


func test_every_crew_finds_its_door_without_crossing_a_wall() -> void:
	for deposit: Deposit in _map.deposits:
		if not DepositLayouts.MODELS.has(deposit.goods):
			continue
		for level: int in [1, 3, 5]:
			var node: DepositNode = _opened(deposit, [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE][level / 2], level)
			node.show_workers(Faction.FRENCH)
			var title: String = "ressource %d en %s, niveau %d" % [deposit.goods, deposit.position, level]
			var way: Array[Vector3] = node._way_home()
			assert_array(way).override_failure_message("%s : pas de chemin" % title).is_not_empty()
			if way.is_empty():
				continue
			var solid: TriangleMesh = _solid_of(node)
			var trip: HomeTrip = HomeTrip.along(way)
			var blocked: PackedVector3Array = []
			# Au départ, ils sont encore dans leur ouvrage.
			for step: int in range(8, ceili(trip.length / 0.1)):
				if _is_blocked(trip._at(step * 0.1), solid):
					blocked.append(trip._at(step * 0.1) - node.position)
			assert_array(blocked).override_failure_message("%s : %s" % [title, blocked]).is_empty()
			node.free()


## Une façade tournée par le joueur ne laisse personne dehors.
func test_a_turned_house_can_still_be_reached() -> void:
	for deposit: Deposit in _map.deposits:
		if not DepositLayouts.MODELS.has(deposit.goods):
			continue
		for turn: int in range(1, OpeningSystem.QUARTERS):
			var node: DepositNode = _opened(deposit, Faction.FRENCH, 2 + turn, turn)
			node.show_workers(Faction.FRENCH)
			assert_array(node._way_home()).override_failure_message(
				"ressource %d en %s, tour %d : pas de chemin" % [deposit.goods, deposit.position, turn]
			).is_not_empty()
			node.free()


func test_a_crew_goes_home_at_dusk_and_works_again_at_dawn() -> void:
	for deposit: Deposit in [_first_of(Goods.FOOD), _first_of(Goods.STONE), _first_of(Goods.FURS)]:
		var node: DepositNode = _opened(deposit, Faction.FRENCH, 2)
		node.show_workers(Faction.FRENCH)
		var crew: LabourersNode = node.workers()
		crew.set_process(false)
		for step: int in 20:
			crew._process(STEP)
		var places: Array[Vector3] = _places_of(crew)
		node.show_workers(Faction.FRENCH, true)
		crew.set_process(false)
		crew._process(STEP)
		assert_int(_seen(crew)).is_equal(4)
		assert_float(_places_of(crew)[0].distance_to(places[0])).is_less(1.0)
		for step: int in DUSK:
			crew._process(STEP)
		assert_int(_seen(crew)).is_equal(0)
		node.show_workers(Faction.FRENCH, false)
		crew.set_process(false)
		for step: int in DUSK:
			var before: Array[Vector3] = _places_of(crew)
			crew._process(STEP)
			for index: int in 4:
				assert_float(_places_of(crew)[index].distance_to(before[index])).is_less(1.0)
		assert_bool(crew.is_away()).is_false()
		assert_int(_seen(crew)).is_equal(4)
		for index: int in 4:
			# Au champ, chacun a déjà repris sa tâche, sans saut.
			if deposit.goods != Goods.FOOD:
				assert_float(_places_of(crew)[index].distance_to(places[index])).is_less(0.3)
		node.free()


func test_a_late_viewer_sees_nobody() -> void:
	var node: DepositNode = _opened(_first_of(Goods.STONE), Faction.FRENCH, 1)
	node.show_workers(Faction.FRENCH, true)
	node.workers()._process(0.01)
	assert_int(_seen(node.workers())).is_equal(0)


## Une vue arrive vingt fois par seconde : chercher un chemin à chacune faisait ramer la nuit.
func test_the_way_home_is_searched_once() -> void:
	var node: DepositNode = _opened(_first_of(Goods.FOOD), Faction.FRENCH, 5)
	node.show_workers(Faction.FRENCH)
	node.show_workers(Faction.FRENCH, true)
	var asked: Array[int] = [0]
	var ground := func(_place: Vector2) -> float:
		asked[0] += 1
		return 1.0
	node._ground = ground
	node.pickers()._ground = ground
	for view: int in 20:
		node.show_workers(Faction.FRENCH, true)
	assert_int(asked[0]).is_equal(0)


func _first_of(goods: int) -> Deposit:
	for deposit: Deposit in _map.deposits:
		if deposit.goods == goods:
			return deposit
	return null


func _opened(deposit: Deposit, faction: int, level: int, turn: int = 0) -> DepositNode:
	var node: DepositNode = auto_free(
		(load("res://game/deposits/deposit_node.tscn") as PackedScene).instantiate()
	)
	node.setup(func(_place: Vector2) -> float: return 1.0)
	node.position = MapSpace.to_scene(deposit.position) + Vector3.UP
	add_child(node)
	node.show_deposit(deposit, DepositLayouts.of(_map, deposit))
	node.show_state(DepositNode.OPENED)
	if deposit.rock == Vector2.ZERO:
		node.show_turn(_map.gate_turn(deposit, _map.nearest_port(deposit.position)))
	node.show_house(faction, level, _map.farm_yard(deposit), 0, 0, 0, null, null, [], turn)
	return node


func _solid_of(node: DepositNode) -> TriangleMesh:
	var faces := PackedVector3Array()
	for holder: Node in [node.get_node("Body"), node.house()]:
		for part: MeshInstance3D in holder.find_children("*", "MeshInstance3D", true, false):
			var is_person: bool = part.find_parent("*TownLife*") != null or part.get_parent() is TownLife
			var material: Material = part.mesh.surface_get_material(0)
			# Le modèle sauvage s'en va à la fin de l'image.
			var is_leaving: bool = node.get_node("Body").get_children().any(func(model: Node) -> bool:
				return model.is_queued_for_deletion() and model.is_ancestor_of(part))
			if is_person or is_leaving or part is LanternGlow or (
				material != null and material.resource_name == DepositNode.CROPS
			):
				continue
			faces.append_array(part.global_transform * part.mesh.get_faces())
	var solid := TriangleMesh.new()
	solid.create_from_faces(faces)
	return solid


func _is_blocked(spot: Vector3, solid: TriangleMesh) -> bool:
	for side: int in 8:
		var foot: Vector3 = spot + Vector3.RIGHT.rotated(Vector3.UP, side * PI / 4.0) * GIRTH
		if not solid.intersect_segment(
			foot + Vector3.UP * 0.3 * HEIGHT, foot + Vector3.UP * 0.9 * HEIGHT
		).is_empty():
			return true
	return false


func _figures(crew: LabourersNode) -> Array[Node]:
	return crew.get_node("Figures").find_children("*", "MeshInstance3D", true, false)


func _places_of(crew: LabourersNode) -> Array[Vector3]:
	var places: Array[Vector3] = []
	for figure: Node3D in _figures(crew):
		places.append(figure.global_position)
	return places


func _seen(crew: LabourersNode) -> int:
	return _figures(crew).filter(func(figure: Node3D) -> bool: return figure.visible).size()
