extends GdUnitTestSuite
## Chaque île a une plaine où deux groupes de 50 soldats tiennent face à face.

## Un groupe : 10 de front sur 5 rangs, un soldat ayant la taille d'un colon.
const FRONT: int = 10
const RANKS: int = 5
const SOLDIER_SPACING: float = 1.25
const GAP_BETWEEN_GROUPS: float = 15.0
const SLOPE: float = 0.05

var _map: SeaMap
var _display: MapDisplay


func before() -> void:
	_map = CaribbeanMap.create()
	_display = (load("res://game/map/map_display.tscn") as PackedScene).instantiate()
	add_child(_display)
	_display.show_map(_map)


func after() -> void:
	_display.free()


func test_every_island_has_a_plain_large_enough_for_two_groups() -> void:
	var depth: float = RANKS * SOLDIER_SPACING * 2.0 + GAP_BETWEEN_GROUPS
	var needed: float = Vector2(FRONT * SOLDIER_SPACING, depth).length() / 2.0
	for island: PackedVector2Array in _map.islands:
		var plains: Array[Plain] = _map.plains.filter(
			func(plain: Plain) -> bool: return SeaMap.is_inside(plain.position, island)
		)
		assert_array(plains).is_not_empty()
		for plain: Plain in plains:
			assert_float(plain.radius).is_greater(needed)


func test_plains_are_free_of_sea_ports_and_deposits() -> void:
	for plain: Plain in _map.plains:
		for angle: int in 16:
			assert_bool(_map.is_land(
				plain.position + Vector2.from_angle(TAU * angle / 16.0) * plain.radius
			)).is_true()
		for port: Vector2 in _map.port_sites + _map.start_ports:
			assert_float(port.distance_to(plain.position)).is_greater(
				plain.radius + Relief.PORT_RADIUS
			)
		for deposit: Deposit in _map.deposits:
			assert_float(deposit.position.distance_to(plain.position)).is_greater(
				plain.radius + Herd.OUTER_RADIUS
			)


func test_plains_are_flat() -> void:
	for plain: Plain in _map.plains:
		var level: float = _display.ground_height(plain.position)
		assert_float(level).is_greater(0.5)
		for angle: int in 12:
			# La grille du relief arrondit le bord.
			var reach: float = plain.radius - Relief.CELL_SIZE * 1.5
			var point: Vector2 = plain.position + Vector2.from_angle(TAU * angle / 12.0) * reach
			assert_float(_display.ground_height(point)).is_equal_approx(level, SLOPE)


## Alf : pas de grand espace vide, les colons coupent les arbres pour bâtir.
func test_trees_cover_the_plains_until_someone_cuts_them() -> void:
	for plain: Plain in _map.plains:
		assert_int(_trees_within(plain.position, plain.radius).size()).is_greater(20)
	var cleared: Plain = _map.plains[0]
	var trees: PackedInt32Array = _map.forest().near(cleared.position, 5.0)
	_display.show_event(MatchEvent.create(
		WoodcuttingSystem.FELLED, {WoodcuttingSystem.TREES: trees}
	))
	assert_array(_trees_within(cleared.position, 5.0)).is_empty()
	assert_array(_trees_within(cleared.position, cleared.radius)).is_not_empty()


## Arbres encore affichés.
func _trees_within(center: Vector2, radius: float) -> Array[int]:
	var found: Array[int] = []
	for plants: Vegetation in _display._forests:
		for ranks: PackedInt32Array in plants._trees.values():
			for tree: int in ranks:
				if _map.forest().position_of(tree).distance_to(center) <= radius:
					found.append(tree)
	return found
