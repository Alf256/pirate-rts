extends GdUnitTestSuite
## Maisons d'exploitation : cinq modèles par camp, qui grandissent, tiennent sur leur place
## et laissent voir le champ.

const FACTIONS: Array[int] = [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]


func test_each_level_is_a_bigger_house_of_its_own() -> void:
	var seen: Dictionary[PackedScene, bool] = {}
	for faction: int in FACTIONS:
		var volume: float = 0.0
		for level: int in range(1, Balance.MAX_LEVEL + 1):
			var scene: PackedScene = FarmhouseModels.house_scene(faction, level)
			assert_bool(seen.has(scene)).is_false()
			seen[scene] = true
			var size: Vector3 = _box_of(scene).size
			assert_float(size.x * size.y * size.z).is_greater(volume * 1.02)
			volume = size.x * size.y * size.z
	assert_int(seen.size()).is_equal(FACTIONS.size() * Balance.MAX_LEVEL)


## La place gardée à côté du gisement (`Forest.FARMHOUSE_CLEARING`) suffit au manoir.
func test_every_house_keeps_within_its_clearing() -> void:
	for faction: int in FACTIONS:
		for level: int in range(1, Balance.MAX_LEVEL + 1):
			for goods: int in FarmhouseModels.TRADES:
				for scene: PackedScene in [
					FarmhouseModels.house_scene(faction, level),
					FarmhouseModels.trade_scene(goods, level),
				]:
					assert_float(_reach_of(scene)).is_less(Forest.FARMHOUSE_CLEARING)


## Un manoir n'est pas un château : trois ou quatre fois la hauteur de ses gens.
func test_the_manor_stays_at_the_scale_of_its_people() -> void:
	for faction: int in FACTIONS:
		var height: float = _box_of(
			FarmhouseModels.house_scene(faction, Balance.MAX_LEVEL)
		).end.y * ModelScale.BUILDING
		assert_float(height).is_between(3.0, 5.0)


func test_a_house_grows_with_its_level_and_its_work_shows() -> void:
	var house: FarmhouseNode = auto_free(FarmhouseNode.new())
	add_child(house)
	house.show_house(Faction.SPANISH, 1, Goods.STONE)
	var cabin: Node = house.get_child(0)
	house.show_house(Faction.SPANISH, 1, Goods.STONE)
	assert_object(house.get_child(0)).is_same(cabin)
	house.show_house(Faction.SPANISH, 5, Goods.STONE)
	assert_bool(cabin.is_queued_for_deletion()).is_true()
	assert_int(house.level()).is_equal(5)
	# La forge fume, comme le manoir.
	assert_object(FarmhouseModels.trade_scene(Goods.STONE, 5)).is_same(
		FarmhouseModels.trade_scene(Goods.GOLD, 5)
	)
	assert_object(FarmhouseModels.trade_scene(Goods.FURS, 5)).is_not_same(
		FarmhouseModels.trade_scene(Goods.FOOD, 5)
	)


func test_a_better_sawmill_changes_its_sawyers_house() -> void:
	var port: PortNode = auto_free(
		(load("res://game/ports/port_node.tscn") as PackedScene).instantiate()
	)
	add_child(port)
	port.set_faction(Faction.FRENCH)
	port.face(Vector2.RIGHT, func(_place: Vector2) -> float: return 0.0)
	port.add_building(Building.SAWMILL, Vector2(12, 0), 0.0)
	var cabin: Node = port.building_model(Building.SAWMILL).get_node(String(PortNode.SAWYER))
	port.show_building_level(0, 3)
	var farm: Node = port.building_model(Building.SAWMILL).get_node(String(PortNode.SAWYER))
	assert_object(farm).is_not_same(cabin)
	port.show_building_level(0, 3)
	assert_object(
		port.building_model(Building.SAWMILL).get_node(String(PortNode.SAWYER))
	).is_same(farm)


func _box_of(scene: PackedScene) -> AABB:
	var model: Node3D = auto_free(scene.instantiate())
	var box := AABB()
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		box = box.merge(part.transform * part.mesh.get_aabb())
	return box


## Du milieu de la place au point le plus loin, à l'échelle du jeu.
func _reach_of(scene: PackedScene) -> float:
	var model: Node3D = auto_free(scene.instantiate())
	var farthest: float = 0.0
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for point: Vector3 in part.mesh.get_faces():
			var place: Vector3 = part.transform * point
			farthest = maxf(farthest, Vector2(place.x, place.z).length())
	return farthest * ModelScale.BUILDING
