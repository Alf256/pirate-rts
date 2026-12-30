extends GdUnitTestSuite
## La boulangerie d'un champ français : dans la clôture, à l'opposé du moulin, un modèle par
## niveau, son chantier puis ses échafaudages. Le champ de blé, lui, vient avec le moulin.

var _map: SeaMap
var _state: Match
var _port: Port
var _node: DepositNode
var _display: DepositDisplay


func before_test() -> void:
	_map = CaribbeanMap.create()
	_state = Match.new(Balance.new(), 1000, _map)
	_state.add_player(1, Faction.FRENCH)
	_port = _state.add_port(1, _map.start_ports[0])
	_port.opened.append(Goods.FOOD)
	_port.mill_level = 1
	var field: Deposit = _map.deposit_for(_port.position, _state.balance.harvest_range, Goods.FOOD)
	_display = auto_free(DepositDisplay.new())
	add_child(_display)
	_display.show_deposits(_map, _map.height_at)
	_node = _display.node_for(field)


## Tout tient dans la clôture, loin de la maison et du moulin, à chaque niveau.
func test_each_level_has_its_model_inside_the_yard() -> void:
	var field: Deposit = _map.deposit_for(_port.position, _state.balance.harvest_range, Goods.FOOD)
	var yard: FarmYard = _map.farm_yard(field)
	_show()
	assert_object(_node.bakery()).is_null()
	for level: int in range(1, Balance.MAX_LEVEL + 1):
		_port.bakery_level = level
		_show()
		assert_int(_node.bakery().level()).is_equal(level)
		await get_tree().process_frame
		var reach := Vector2.ZERO
		for part: MeshInstance3D in _node.bakery().find_children("*", "MeshInstance3D", true, false):
			for corner: Vector3 in part.mesh.get_faces():
				var spot: Vector2 = MapSpace.to_map(part.global_transform * corner) - yard.bakery_place()
				reach = reach.max(spot.rotated(-yard.outward.angle()).abs())
		assert_float(reach.x).is_less(FarmYard.DEPTH / 2.0)
		assert_float(reach.y).is_less(yard.width / 2.0)


func test_it_rises_by_stages_then_wears_scaffolds() -> void:
	for level: int in Balance.MAX_LEVEL:
		_port.bakery_level = level
		var site: Worksite = TestMaps.start_works(
			_state, _port, Worksite.Kind.EXTENSION, _map.bakery_place(
				_map.deposit_for(_port.position, _state.balance.harvest_range, Goods.FOOD)
			)
		)
		site.goods = Goods.FOOD
		site.extension = FarmExtension.BAKERY
		var seen: Array[Array] = []
		for progress: float in [0.1, 0.6]:
			site.work_done = site.work_time * progress
			_show()
			var model: Node3D = _node.bakery().site() if level == 0 else _node.bakery().works()
			seen.append(model.find_children("stage_*", "Node3D", true, false).filter(
				func(layer: Node3D) -> bool: return layer.visible
			).map(func(layer: Node3D) -> StringName: return layer.name))
			assert_object(_node.house().works()).is_null()
			assert_object(_node.mill().works()).is_null()
		assert_array(seen[0]).is_not_empty()
		assert_array(seen[1]).is_not_equal(seen[0])
		_state.worksites.erase(site.id)
		_show()
		assert_bool(_node.bakery() == null or _node.bakery().works() == null).is_true()


func test_the_wheat_comes_with_the_mill() -> void:
	_port.mill_level = 0
	_show()
	assert_object(_node.wheat()).is_null()
	assert_object(_node.wide_fence()).is_null()
	_port.mill_level = 1
	_show()
	assert_object(_node.wheat()).is_not_null()
	assert_object(_node.wide_fence()).is_not_null()


## Chaque niveau de la ferme ajoute un ouvrier dans les rangs de ses deux champs.
func test_each_level_brings_one_more_worker() -> void:
	for level: int in range(1, Balance.MAX_LEVEL + 1):
		_port.opened_levels[Goods.FOOD] = level
		_show()
		assert_int(_seen(_node.workers()) + _seen(_node.pickers().workers())).is_equal(3 + level)
		var in_wheat: int = 0
		for crew: FieldCrew in _node.wheat().crews():
			in_wheat += _seen(crew.workers())
		assert_int(in_wheat).is_equal(3 + level)


## Ils restent dans leur champ le jour et rentrent le soir à la porte de la boulangerie.
func test_the_harvesters_of_the_wheat_stay_in_it_and_go_home() -> void:
	_port.opened_levels[Goods.FOOD] = 5
	_port.bakery_level = 5
	_show()
	var field: Deposit = _map.deposit_for(_port.position, _state.balance.harvest_range, Goods.FOOD)
	var yard: FarmYard = _map.farm_yard(field)
	for crew: FieldCrew in _node.wheat().crews():
		for step: int in 200:
			_node.wheat().show_share(lerpf(CropCycle.RIPE, 0.9, step / 200.0))
			crew.workers()._process(0.4)
			for hand: FieldHand in crew.workers()._hands:
				if hand.is_reaping() and step > 40:
					var spot: Vector2 = hand.place() - yard.wheat_place()
					spot = spot.rotated(-yard.outward.angle()).abs()
					assert_bool(spot.x <= yard.field_reach and spot.y <= yard.width / 2.0).is_true()
		var way: Array[Vector3] = crew._way_home(_node._path)
		assert_array(way).is_not_empty()
		if not way.is_empty():
			assert_float(MapSpace.to_map(way[-1]).distance_to(yard.bakery_place())).is_less(
				FarmYard.DEPTH / 2.0
			)


func _seen(crew: LabourersNode) -> int:
	return crew.find_children("*", "MeshInstance3D", true, false).filter(
		func(figure: Node3D) -> bool: return figure.visible
	).size()


func _show() -> void:
	_display.show_view(PlayerView.capture(_state, 1))
