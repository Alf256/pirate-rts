extends GdUnitTestSuite
## Maisons d'exploitation : cinq modèles par camp, qui grandissent, tiennent sur leur place
## et laissent voir le champ.

const FACTIONS: Array[int] = [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]


func test_each_level_is_a_bigger_house_of_its_own() -> void:
	var seen: Dictionary[PackedScene, bool] = {}
	for faction: int in FACTIONS:
		# Chez les Français, la ferme a ses propres modèles.
		for goods: int in ([Goods.STONE, Goods.FOOD] if faction == Faction.FRENCH else [Goods.STONE]):
			var volume: float = 0.0
			for level: int in range(1, Balance.MAX_LEVEL + 1):
				var scene: PackedScene = FarmhouseModels.house_scene(faction, level, goods)
				assert_bool(seen.has(scene)).is_false()
				seen[scene] = true
				var size: Vector3 = _box_of(scene).size
				assert_float(size.x * size.y * size.z).is_greater(volume * 1.02)
				volume = size.x * size.y * size.z
	assert_int(seen.size()).is_equal((FACTIONS.size() + 1) * Balance.MAX_LEVEL)


## Seul le champ des Français devient une ferme : leur carrière garde sa maison, et les autres
## camps leurs champs.
func test_only_the_french_field_is_a_farm() -> void:
	for faction: int in FACTIONS:
		for goods: int in FarmhouseModels.TRADES:
			assert_bool(
				FarmhouseModels.house_scene(faction, 1, goods) in FarmhouseModels.FRENCH_FARMS
			).is_equal(faction == Faction.FRENCH and goods == Goods.FOOD)
	assert_str(Deposit.title(Goods.FOOD, Faction.FRENCH)).is_equal("Ferme")
	assert_str(Deposit.title(Goods.FOOD, Faction.PIRATE)).is_equal("Champ")
	assert_str(Deposit.title(Goods.STONE, Faction.FRENCH)).is_equal("Carrière")


## Large comme la cour d'une carrière au plus, et moins profonde que la clôture.
func test_every_house_keeps_inside_its_fence() -> void:
	var yard: Vector2 = Vector2(FarmYard.WIDTH, FarmYard.DEPTH) / 2.0
	for faction: int in FACTIONS:
		for level: int in range(1, Balance.MAX_LEVEL + 1):
			for goods: int in FarmhouseModels.TRADES:
				for scene: PackedScene in [
					FarmhouseModels.house_scene(faction, level, goods),
					FarmhouseModels.trade_scene(goods, level),
					ReserveModels.scene(faction, goods),
				]:
					var box: AABB = _box_of(scene)
					var farthest: Vector3 = box.position.abs().max(box.end.abs()) * ModelScale.BUILDING
					assert_float(farthest.x).is_less(yard.x)
					assert_float(farthest.z).is_less(yard.y)


## Une seule clôture entoure le champ et la maison, qui le regarde.
func test_the_house_and_its_field_are_one_farm() -> void:
	var map: SeaMap = CaribbeanMap.create()
	for deposit: Deposit in map.deposits:
		var node: DepositNode = auto_free(
			(load("res://game/deposits/deposit_node.tscn") as PackedScene).instantiate()
		)
		node.setup(func(_place: Vector2) -> float: return 1.0)
		node.position = MapSpace.to_scene(deposit.position)
		add_child(node)
		node.show_deposit(deposit, DepositLayouts.of(map, deposit))
		node.show_state(DepositNode.OPENED)
		if deposit.rock == Vector2.ZERO:
			node.show_turn(map.gate_turn(deposit, map.nearest_port(deposit.position)))
		var yard: FarmYard = map.farm_yard(deposit)
		# Avec un moulin et une boulangerie, la clôture d'un champ entoure aussi leur place.
		node.show_house(Faction.FRENCH, 1, yard, 0, absi(yard.mill_side), int(yard.has_wheat))
		var posts: Array[Vector2] = _fence_of(node)
		var around: PackedVector2Array = Geometry2D.convex_hull(PackedVector2Array(posts))
		var spots: Array[Vector2] = [yard.place]
		if deposit.rock == Vector2.ZERO:
			spots.append(deposit.position)
		if yard.mill_side != 0:
			spots.append(yard.mill_place())
		if yard.has_wheat:
			spots.append_array([yard.wheat_place(), yard.bakery_place()])
		for spot: Vector2 in spots:
			assert_bool(FarmDomain.encloses(around, spot)).is_true()
		assert_bool(posts.any(func(post: Vector2) -> bool:
			return yard.distance_to(post) < 0.01 and yard.place.distance_to(post) < 2.5
		)).override_failure_message("Une clôture coupe la cour").is_false()


## Seul le joueur peut tourner une façade vers la clôture du fond.
func test_no_house_faces_the_back_of_its_fence() -> void:
	for step: int in 48:
		var outward: Vector2 = Vector2.from_angle(TAU * step / 48.0)
		var yaw: float = FarmhouseNode.home_yaw(outward)
		assert_float(Vector2(sin(yaw), cos(yaw)).dot(outward)).is_less(0.01)
		assert_float(angle_difference(yaw, FarmhouseNode.home_yaw(outward, 2))).is_not_equal(0.0)


## Un manoir n'est pas un château : trois ou quatre fois la hauteur de ses gens.
func test_the_manor_stays_at_the_scale_of_its_people() -> void:
	for faction: int in FACTIONS:
		var height: float = _box_of(
			FarmhouseModels.house_scene(faction, Balance.MAX_LEVEL, Goods.STONE)
		).end.y * ModelScale.BUILDING
		assert_float(height).is_between(3.0, 5.0)
	# Le mât de la ferme dépasse ses cheminées.
	assert_float(_box_of(
		FarmhouseModels.house_scene(Faction.FRENCH, Balance.MAX_LEVEL, Goods.FOOD)
	).end.y * ModelScale.BUILDING).is_between(4.5, 5.5)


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
	var cabin: Node = port.building_model(Building.SAWMILL).get_node(PortNode.SAWYER)
	port.show_building_level(0, 3)
	var farm: Node = port.building_model(Building.SAWMILL).get_node(PortNode.SAWYER)
	assert_object(farm).is_not_same(cabin)
	port.show_building_level(0, 3)
	assert_object(
		port.building_model(Building.SAWMILL).get_node(PortNode.SAWYER)
	).is_same(farm)


func _box_of(scene: PackedScene) -> AABB:
	var model: Node3D = auto_free(scene.instantiate())
	var box := AABB()
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		box = box.merge(part.transform * part.mesh.get_aabb())
	return box


## Où sont les piquets et les lisses de la clôture, sur la carte.
func _fence_of(node: DepositNode) -> Array[Vector2]:
	var fence: Node3D = node.wide_fence()
	if fence == null:
		fence = node._fence
	var points: Array[Vector2] = []
	for part: MeshInstance3D in fence.find_children("*", "MeshInstance3D", true, false):
		for point: Vector3 in part.mesh.get_faces():
			points.append(MapSpace.to_map(part.global_transform * point))
	return points
