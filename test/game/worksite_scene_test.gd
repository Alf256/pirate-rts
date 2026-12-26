extends GdUnitTestSuite
## Ce que l'on voit d'un chantier : ses ouvriers, ses charrettes et ses livraisons.

const PLACE: Vector2 = Vector2(18, 18)
const FIELD: Vector2 = Vector2(-45, 10)

var _state: Match
var _port: Port
var _display: WorksiteDisplay


func before_test() -> void:
	var map := SeaMap.open_sea()
	map.deposits.append(Deposit.create(Goods.FOOD, FIELD))
	_state = Match.new(Balance.new(), 1000, map)
	_state.add_player(1, Faction.FRENCH)
	_port = _state.add_port(1, Vector2.ZERO)
	_display = auto_free(WorksiteDisplay.new())
	add_child(_display)
	_display.setup(map, func(_point: Vector2) -> float: return 0.0)


func test_workers_hammer_beside_each_kind_of_work() -> void:
	_port.add_building(Building.DISTILLERY, -PLACE)
	_port.opened.append(Goods.FOOD)
	var places: Dictionary[Worksite.Kind, Vector2] = {
		Worksite.Kind.BUILDING: PLACE, Worksite.Kind.EXPLOITATION: FIELD,
		Worksite.Kind.UPGRADE: -PLACE, Worksite.Kind.HARBOUR_LIGHT: _port.position,
	}
	for kind: Worksite.Kind in places:
		var site: Worksite = TestMaps.start_works(
			_state, _port, kind, places[kind],
			Building.TOWER if kind == Worksite.Kind.BUILDING else Building.NONE
		)
		if kind == Worksite.Kind.EXPLOITATION:
			site.goods = Goods.FOOD
		site.is_working = true
		_show()
		var crew: LabourersNode = _display.crew_for(site.id)
		assert_bool(crew.is_working()).is_true()
		assert_int(crew.task()).is_equal(LabourersNode.Task.HAMMER)
		assert_float(MapSpace.to_map(crew.global_position).distance_to(places[kind])).is_between(
			2.0, _state.balance.port_radius
		)


func test_they_stop_while_they_wait_and_leave_at_the_end() -> void:
	var site: Worksite = TestMaps.start_works(
		_state, _port, Worksite.Kind.BUILDING, PLACE, Building.TOWER
	)
	_show()
	assert_bool(_display.crew_for(site.id).is_working()).is_false()
	_state.worksites.clear()
	_show()
	assert_object(_display.crew_for(site.id)).is_null()


func test_the_panel_says_what_has_arrived_then_the_time_left() -> void:
	var panel: WorksitesPanel = auto_free(
		(load("res://game/worksites/worksites_panel.tscn") as PackedScene).instantiate()
	)
	add_child(panel)
	panel.show_port(_port, PlayerView.capture(_state, 1))
	assert_str((panel.get_node("%Carts") as Label).text).is_equal(
		"Charrettes de chantier : 0 libre, 0 occupée"
	)
	var site: Worksite = TestMaps.start_works(
		_state, _port, Worksite.Kind.BUILDING, PLACE, Building.TOWER
	)
	site.price = {Goods.STONE: 2, Goods.WOOD: 1}
	for step: SiteCart.Step in [SiteCart.Step.HOME, SiteCart.Step.HOME, SiteCart.Step.OUT]:
		_add_cart(step)
	panel.show_port(_port, PlayerView.capture(_state, 1))
	assert_str((panel.get_node("%Carts") as Label).text).is_equal(
		"Charrettes de chantier : 2 libres, 1 occupée"
	)
	assert_str(panel.line_for(site.id).text).is_equal("Tour : 0/3 livraisons, les ouvriers attendent")
	site.brought = {Goods.STONE: 2}
	site.is_working = true
	panel.show_port(_port, PlayerView.capture(_state, 1))
	assert_str(panel.line_for(site.id).text).is_equal("Tour : 2/3 livraisons")
	site.brought[Goods.WOOD] = 1
	site.work_done = site.work_time - 30.0
	panel.show_port(_port, PlayerView.capture(_state, 1))
	assert_str(panel.line_for(site.id).text).is_equal("Tour : 0:30")


func test_the_carts_of_a_site_leave_the_port_loaded() -> void:
	var roads: RoadDisplay = auto_free(
		(load("res://game/roads/road_display.tscn") as PackedScene).instantiate()
	)
	add_child(roads)
	roads.setup(func(_point: Vector2) -> float: return 0.0)
	var cart: SiteCart = _add_cart(SiteCart.Step.OUT)
	cart.carried = Goods.STONE
	roads.show_view(PlayerView.capture(_state, 1))
	assert_object(roads.cart_node(cart.id)).is_not_null()
	_state.site_carts.clear()
	roads.show_view(PlayerView.capture(_state, 1))
	assert_object(roads.cart_node(cart.id)).is_null()


func _add_cart(step: SiteCart.Step) -> SiteCart:
	var cart := SiteCart.new()
	cart.id = _state.new_id()
	cart.owner_id = 1
	cart.port_id = _port.id
	cart.position = Vector2(9, 9)
	cart.step = step
	_state.site_carts[cart.id] = cart
	return cart


func _show() -> void:
	_display.show_view(PlayerView.capture(_state, 1))
