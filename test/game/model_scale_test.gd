extends GdUnitTestSuite
## Les modèles gardent les tailles du tableau de docs/SPEC.md. Elles sont
## mesurées sur les modèles eux-mêmes, en unités de carte.

const TOLERANCE: float = 0.15

const DEER_MODEL: PackedScene = preload("res://assets/models/deer.glb")
const SHEEP_MODEL: PackedScene = preload("res://assets/models/sheep.glb")
const BADGER_MODEL: PackedScene = preload("res://assets/models/badger.glb")
const SETTLER_MODEL: PackedScene = preload("res://game/settlers/settler.tscn")


func test_every_kind_of_model_has_the_size_of_the_specification() -> void:
	for faction: int in FactionModels.SHIPS:
		_assert_size(_length(FactionModels.SHIPS[faction], ModelScale.SHIP), 4.2)
		_assert_size(_length(FactionModels.PORTS[faction], ModelScale.PORT), 7.4)
		_assert_size(_height(FactionModels.HOUSES[faction][0], ModelScale.HOUSE), 1.8)
		_assert_size(_height(FactionModels.HOUSES[faction][1], ModelScale.HOUSE), 2.1)
	_assert_size(_height(Vegetation.MODELS[&"tree"], ModelScale.PLANT * Vegetation.TREE_SIZE), 1.6)
	_assert_size(_height(DEER_MODEL, ModelScale.DEER), 0.7)
	_assert_size(_height(SETTLER_MODEL, ModelScale.SETTLER), 0.5)
	_assert_size(_height(SHEEP_MODEL, ModelScale.SHEEP), 0.3)
	_assert_size(_height(BADGER_MODEL, ModelScale.BADGER), 0.12)


func test_from_the_settler_to_the_island_each_is_larger_than_the_one_before() -> void:
	var sizes: Array[float] = [
		_height(SETTLER_MODEL, ModelScale.SETTLER),
		_height(DEER_MODEL, ModelScale.DEER),
		_height(Vegetation.MODELS[&"tree"], ModelScale.PLANT * Vegetation.TREE_SIZE),
		_height(FactionModels.HOUSES[Faction.FRENCH][0], ModelScale.HOUSE),
		_length(FactionModels.SHIPS[Faction.FRENCH], ModelScale.SHIP),
		Town.MAX_RADIUS * 2.0,
		_smallest_island(),
	]
	for index: int in sizes.size() - 1:
		assert_float(sizes[index]).is_less(sizes[index + 1])
	# Un port est un bourg, une île porte bien plus qu'un bourg.
	assert_float(sizes[5]).is_greater(sizes[4] * 4.0)
	assert_float(sizes[6]).is_greater(sizes[5] * 2.0)


func test_a_town_stands_on_dry_land_around_its_port() -> void:
	var ground: Callable = func(point: Vector2) -> float: return -point.x
	var town: Town = auto_free(Town.new())
	town.build(Faction.ENGLISH, Vector2.ZERO, Vector2.RIGHT, ground)
	assert_int(town.get_child_count()).is_greater(8)
	for house: Node3D in town.get_children():
		assert_float(house.position.y).is_greater_equal(Town.LOWEST_GROUND)
		assert_float(Vector2(house.position.x, house.position.z).length()).is_between(
			Town.MIN_RADIUS - 0.01, Town.MAX_RADIUS + 0.01
		)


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


func _height(model: PackedScene, scale: float) -> float:
	return _box(model).size.y * scale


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
