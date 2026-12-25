extends GdUnitTestSuite
## Des bâtiments serrés partagent leur lumière la nuit au lieu de l'ajouter.

const CLOSE: float = 6.0

var _town: Node3D


func before_test() -> void:
	DayLight.lamps = 1.0
	_town = auto_free(Node3D.new())
	add_child(_town)


func after_test() -> void:
	DayLight.lamps = 0.0


func test_a_lonely_building_keeps_all_its_light() -> void:
	var alone: Node3D = _build(Vector3.ZERO)
	_build(Vector3(NightLamp.REACH + 1.0, 0.0, 0.0))
	await _wait()
	assert_float(_energy_of(alone)).is_equal_approx(NightLamp.ENERGY, NightLamp.ENERGY * 0.1)


func test_a_crowded_port_is_not_brighter_with_each_building() -> void:
	var center: Node3D = _build(Vector3.ZERO)
	for index: int in 6:
		_build(Vector3(CLOSE, 0.0, 0.0).rotated(Vector3.UP, index * TAU / 6.0))
	await _wait()
	var total: float = 0.0
	for model: Node3D in _town.get_children():
		assert_float(_energy_of(model)).is_greater(0.0)
		total += _energy_of(model)
	assert_float(total).is_less(NightLamp.ENERGY * 2.5)
	# Les autres détruits, celui qui reste retrouve toute sa lumière.
	for model: Node3D in _town.get_children():
		if model != center:
			model.queue_free()
	await _wait()
	assert_float(_energy_of(center)).is_equal_approx(NightLamp.ENERGY, NightLamp.ENERGY * 0.1)


## Posé avant d'être déplacé, comme dans un port.
func _build(place: Vector3) -> Node3D:
	var model := Node3D.new()
	_town.add_child(model)
	NightLamp.hang(model)
	model.position = place
	return model


func _energy_of(model: Node3D) -> float:
	return (model.find_children("*", "NightLamp", true, false)[0] as NightLamp).light_energy


func _wait() -> void:
	for _frame: int in 3:
		await await_idle_frame()
