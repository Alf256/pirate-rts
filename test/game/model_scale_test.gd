extends GdUnitTestSuite
## Les modèles gardent les tailles du tableau de docs/SPEC.md. Elles sont
## mesurées sur les modèles eux-mêmes, en unités de carte.

const TOLERANCE: float = 0.15
const SHIP_LENGTHS: Dictionary[int, float] = {
	ShipClass.NONE: 8.4,
	ShipClass.SMALL: 5.4,
	ShipClass.FRIGATE: 8.0,
	ShipClass.GALLEON: 9.1,
	ShipClass.SHIP_OF_THE_LINE: 10.5,
	ShipClass.WHALER: 7.4,
	ShipClass.FISHING_BOAT: 2.7,
}

const DEER_MODEL: PackedScene = preload("res://assets/models/deer.glb")
const SHEEP_MODEL: PackedScene = preload("res://assets/models/sheep.glb")
const BADGER_MODEL: PackedScene = preload("res://assets/models/badger.glb")
const AGOUTI_MODEL: PackedScene = preload("res://assets/models/agouti.glb")
const GUINEA_FOWL_MODEL: PackedScene = preload("res://assets/models/guinea_fowl.glb")
const LABOURERS_MODEL: PackedScene = preload("res://assets/models/labourers_english.glb")


func test_every_kind_of_model_has_the_size_of_the_specification() -> void:
	for look: int in ShipModels.SCENES:
		_assert_size(_ship_length(look), 8.4)
	for ship_class: int in SHIP_LENGTHS:
		_assert_size(8.4 * ModelScale.SHIP_CLASSES[ship_class], SHIP_LENGTHS[ship_class])
	for faction: int in FactionModels.PORTS:
		_assert_size(_length(FactionModels.PORTS[faction], ModelScale.PORT), 11.5)
		_assert_size(_height(FarmhouseModels.house_scene(faction, 1, Goods.FOOD), ModelScale.BUILDING), 2.0)
		_assert_size(
			_height(FarmhouseModels.house_scene(faction, Balance.MAX_LEVEL, Goods.STONE), ModelScale.BUILDING), 3.5
		)
	_assert_size(_height(Vegetation.MODELS[&"palm"], Forest.PLANT_SCALE), 2.9)
	_assert_size(_height(Vegetation.MODELS[&"palm_royal"], Forest.PLANT_SCALE), 4.3)
	_assert_size(_height(Vegetation.MODELS[&"fan_palm"], Forest.PLANT_SCALE), 2.2)
	_assert_size(_height(Vegetation.MODELS[&"jungle_tree"], Forest.PLANT_SCALE), 3.6)
	_assert_size(_height(Vegetation.MODELS[&"kapok"], Forest.PLANT_SCALE), 5.6)
	_assert_size(_height(DEER_MODEL, ModelScale.DEER), 1.05)
	_assert_size(_height(LABOURERS_MODEL, ModelScale.TOWNSFOLK), 0.8)
	_assert_size(_height(SHEEP_MODEL, ModelScale.SHEEP), 0.4)
	_assert_size(_height(BADGER_MODEL, ModelScale.BADGER), 0.29)
	_assert_size(_height(AGOUTI_MODEL, ModelScale.AGOUTI), 0.37)
	_assert_size(_height(GUINEA_FOWL_MODEL, ModelScale.GUINEA_FOWL), 0.41)
	_assert_size(_length(Shoal.MODEL, ModelScale.FISH), 2.1)
	_assert_size(_length(Parrots.MODELS[0], ModelScale.PARROT), 1.5)
	_assert_size(_length(Pod.MODEL, ModelScale.DOLPHIN), 2.5)
	var whales: Dictionary[int, float] = {
		WhaleBreed.HUMPBACK: 8.0, WhaleBreed.BLUE: 11.2, WhaleBreed.SPERM: 9.2,
	}
	for breed: int in whales:
		_assert_size(
			_length(WhaleLook.MODELS[breed], ModelScale.WHALE * WhaleLook.SIZES[breed]), whales[breed]
		)


## Un épi arrive à l'épaule d'un fermier, un buisson d'épices à sa taille.
func test_crops_never_hide_a_farmer() -> void:
	var farmer: float = _height(LABOURERS_MODEL, ModelScale.TOWNSFOLK)
	var heights: Dictionary[int, float] = {Goods.FOOD: 0.75, Goods.SPICES: 0.55}
	for goods: int in Forest.FIELDS:
		assert_float(_crop_height(DepositNode.WILD_MODELS[goods])).is_between(farmer * 0.5, farmer)
		if goods == Goods.FOOD:
			# Un maïs mûr dépasse un peu les paysans, qui l'écartent en passant (`show_walkers`).
			_assert_size(_corn_height(), 0.95)
			assert_float(_corn_height()).is_between(farmer * 0.5, farmer * 1.2)
			continue
		for field: PackedScene in DepositLayouts.MODELS[goods]:
			assert_float(_crop_height(field)).is_between(farmer * 0.5, farmer)
			_assert_size(_crop_height(field), heights[goods])


func test_from_the_farmer_to_the_island_each_is_larger_than_the_one_before() -> void:
	var sizes: Array[float] = [
		_height(LABOURERS_MODEL, ModelScale.TOWNSFOLK),
		_height(DEER_MODEL, ModelScale.DEER),
		_height(FarmhouseModels.house_scene(Faction.FRENCH, 1, Goods.FOOD), ModelScale.BUILDING),
		_height(Vegetation.MODELS[&"jungle_tree"], Forest.PLANT_SCALE),
		_length(ShipModels.SCENES[ShipModels.Look.FRIGATE], ModelScale.SHIP),
		_length(FactionModels.PORTS[Faction.FRENCH], ModelScale.PORT),
		_smallest_island(),
	]
	for index: int in sizes.size() - 1:
		assert_float(sizes[index]).is_less(sizes[index + 1])
	# Même la plus petite île laisse de la place pour bâtir autour du port.
	assert_float(sizes[6]).is_greater(sizes[5] * 5.0)


## La simulation ne connaît que ces nombres, pas les modèles.
func test_the_rules_know_the_size_of_the_ships() -> void:
	var balance := Balance.new()
	for look: int in ShipModels.SCENES:
		_assert_size(_ship_length(look), balance.ship_length)
	assert_dict(balance.class_sizes).is_equal(ModelScale.SHIP_CLASSES)
	for scene: PackedScene in FactionModels.PORTS.values():
		# Un navire qui vient droit sur un port s'arrête avant le bout du ponton.
		var pier: float = _box(scene).end.x * ModelScale.PORT
		assert_float(pier + balance.ship_length / 2.0).is_less(balance.ship_coast_clearance)


func test_labels_keep_their_size_on_screen_when_zooming() -> void:
	var viewport: SubViewport = auto_free(SubViewport.new())
	var camera := Camera3D.new()
	camera.size = SignScale.REFERENCE
	var parent := Node3D.new()
	var label := Label3D.new()
	label.position.y = 10.0
	parent.add_child(label)
	viewport.add_child(camera)
	viewport.add_child(parent)
	add_child(viewport)
	SignScale.follow(parent, [label])
	camera.size = SignScale.REFERENCE / 3.0
	await await_millis(50)
	assert_float(label.scale.x).is_equal_approx(1.0 / 3.0, 0.01)
	assert_float(label.position.y).is_equal_approx(10.0 / 3.0, 0.05)


func test_signs_stay_above_the_model_when_zooming_in() -> void:
	var viewport: SubViewport = auto_free(SubViewport.new())
	var camera := Camera3D.new()
	camera.size = SignScale.REFERENCE / 10.0
	viewport.add_child(camera)
	add_child(viewport)
	var ship: ShipNode = load("res://game/ships/ship_node.tscn").instantiate()
	viewport.add_child(ship)
	var port: PortNode = load("res://game/ports/port_node.tscn").instantiate()
	viewport.add_child(port)
	for ship_class: int in ModelScale.SHIP_CLASSES:
		var look: ShipModels.Look = ShipModels.look_of(ShipType.GALLEON, Faction.SPANISH, ship_class)
		ship.set_look(ShipType.GALLEON, Faction.SPANISH, ship_class)
		await await_millis(20)
		assert_float(ship.get_node("HullBar").position.y).is_greater(
			_height(ShipModels.SCENES[look], ModelScale.SHIP * ModelScale.SHIP_CLASSES[ship_class])
		)
	for scene: PackedScene in FactionModels.PORTS.values():
		assert_float(port.get_node("Signs/LevelLabel").position.y).is_greater(
			_height(scene, ModelScale.PORT)
		)


func _ship_length(look: int) -> float:
	return _length(
		ShipModels.SCENES[look], ShipModels.scale_of(look as ShipModels.Look, ShipClass.NONE)
	)


func _assert_size(size: float, expected: float) -> void:
	assert_float(size).is_between(expected * (1.0 - TOLERANCE), expected * (1.0 + TOLERANCE))


func _smallest_island() -> float:
	var smallest: float = INF
	for island: PackedVector2Array in CaribbeanMap.create().islands:
		var box := Rect2(island[0], Vector2.ZERO)
		for point: Vector2 in island:
			box = box.expand(point)
		smallest = minf(smallest, minf(box.size.x, box.size.y))
	return smallest


func _length(model: PackedScene, scale: float) -> float:
	var size: Vector3 = _box(model).size * scale
	return maxf(size.x, size.z)


## Au-dessus du sol : les fondations et les racines ne comptent pas.
## Seuls les plants portent la matière des feuillages.
func _crop_height(scene: PackedScene) -> float:
	var model: Node = auto_free(scene.instantiate())
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if part.mesh.surface_get_material(0).resource_name in ["foliage", "crops"]:
			return part.get_aabb().end.y * ModelScale.DEPOSIT
	return 0.0


## Le maïs mûr d'un champ cultivé pousse à part du modèle.
func _corn_height() -> float:
	var field: Node3D = auto_free(Node3D.new())
	return FieldPlants.plant_in(field, false).height()


func _height(model: PackedScene, scale: float) -> float:
	return _box(model).end.y * scale


func _box(model: PackedScene) -> AABB:
	var root: Node3D = auto_free(model.instantiate())
	var box := AABB()
	var is_first: bool = true
	for part: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var place: Transform3D = part.transform
		var parent: Node = part.get_parent()
		while parent != root:
			place = (parent as Node3D).transform * place
			parent = parent.get_parent()
		var part_box: AABB = place * part.get_aabb()
		box = part_box if is_first else box.merge(part_box)
		is_first = false
	return box
