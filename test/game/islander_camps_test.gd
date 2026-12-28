extends GdUnitTestSuite
## Les exploitations des Indigènes à l'écran : un camp d'un seul tenant, sans ferme.

const VIEWER: int = 1
const PORT: Vector2 = Vector2.ZERO

var _map: SeaMap
var _state: Match
var _port: Port
var _deposits: DepositDisplay


func before_test() -> void:
	_map = SeaMap.open_sea()
	_map.deposits = [
		Deposit.create(Goods.FOOD, Vector2(30, -18)), Deposit.create(Goods.FURS, Vector2(-28, -20)),
		Deposit.create(Goods.STONE, Vector2(-24, 30)),
	]
	_map.deposits[2].rock = Vector2.UP
	_state = Match.new(Balance.new(), 1000, _map)
	_state.add_player(VIEWER, Faction.ISLANDER)
	_state.add_player(2, Faction.FRENCH)
	_port = _state.add_port(VIEWER, PORT)
	_port.opened = [Goods.FOOD, Goods.FURS, Goods.STONE]
	for goods: int in [Goods.FOOD, Goods.STONE]:
		var cart := FarmCart.new()
		cart.id = _state.new_id()
		cart.owner_id = VIEWER
		cart.port_id = _port.id
		cart.goods = goods
		cart.hands = 4
		_state.farm_carts[cart.id] = cart
	_deposits = auto_free(DepositDisplay.new())
	add_child(_deposits)
	_deposits.show_deposits(_map, func(_place: Vector2) -> float: return 1.0)


func test_a_camp_has_neither_farm_nor_fence_and_its_people_work() -> void:
	_show()
	for deposit: Deposit in _map.deposits:
		var node: DepositNode = _deposits.node_for(deposit)
		assert_object(node.house()).is_null()
		assert_int(node.get_node("Body").get_children().filter(
			func(model: Node) -> bool: return not model.is_queued_for_deletion()
		).size()).is_equal(1)
		assert_bool(node.workers().is_working()).is_true()


func test_the_gate_of_a_camp_faces_its_port() -> void:
	_show()
	var node: DepositNode = _deposits.node_for(_map.deposits[0])
	var model: Node3D = node.get_node("Body").get_child(-1)
	var ahead: Vector3 = model.global_basis.x
	var gate: Vector2 = Vector2.DOWN.rotated(_map.gate_turn(_map.deposits[0], PORT))
	assert_float(Vector2(ahead.x, ahead.z).normalized().dot(gate)).is_greater(0.99)


func test_the_quarry_leans_on_the_mountain() -> void:
	_show()
	var model: Node3D = _deposits.node_for(_map.deposits[2]).get_node("Body").get_child(-1)
	var ahead: Vector3 = model.global_basis.x
	assert_float(Vector2(ahead.x, ahead.z).normalized().dot(Vector2.DOWN)).is_greater(0.99)


func test_its_people_sleep_in_the_hut() -> void:
	_show()
	_state.time = _state.balance.day_duration + 1.0
	_show()
	for deposit: Deposit in _map.deposits:
		assert_bool(_deposits.node_for(deposit).workers().is_away()).is_true()


func test_its_reserve_is_a_granary_where_the_player_put_it() -> void:
	_port.reserve_levels[Goods.FOOD] = 1
	_show()
	var node: DepositNode = _deposits.node_for(_map.deposits[0])
	var spot: Vector2 = FarmDomain.of_farm(
		_state.balance, _map, _port, [] as Array[Worksite], _map.deposits[0]
	).spot_of(FarmExtension.RESERVE).place
	assert_object(node._granary).is_not_null()
	var middle: Vector3 = node._granary.global_transform * ExtensionModels.foot_of(
		FactionModels.VILLAGE[Building.WAREHOUSE]
	)
	assert_float(MapSpace.to_map(middle).distance_to(spot)).is_less(0.6)


func test_a_camp_becomes_a_farm_when_its_village_is_taken() -> void:
	_show()
	_state.transfer_port(_port, 2)
	_port.harvestable = [Goods.FOOD, Goods.FURS]
	_show(2)
	assert_object(_deposits.node_for(_map.deposits[0]).house()).is_not_null()
	_state.transfer_port(_port, VIEWER)
	_show()
	assert_object(_deposits.node_for(_map.deposits[0]).house()).is_null()


func test_names_and_pictures_are_theirs() -> void:
	assert_str(Deposit.exploitation(Goods.FOOD, Faction.ISLANDER)).is_equal("Camp des cueilleurs")
	assert_str(Deposit.exploitation(Goods.FURS, Faction.ISLANDER)).is_equal("Camp de dressage")
	assert_str(Deposit.exploitation(Goods.STONE, Faction.ISLANDER)).is_equal("Carrière")
	assert_str(Building.title(Building.FISHING_HUT, Faction.ISLANDER)).is_equal("Village de pêche")
	assert_str(Building.title(Building.FISHING_HUT, Faction.PIRATE)).is_equal("Cabane de pêcheur")
	for goods: int in [Goods.FOOD, Goods.FURS, Goods.STONE]:
		assert_object(Portraits.exploitation(goods, Faction.ISLANDER)).is_not_same(
			Portraits.exploitation(goods, Faction.PIRATE)
		)


func test_as_many_marmosets_as_the_player_sent() -> void:
	_state.farm_cart_for(_port, Goods.FOOD).hands = 1
	_state.farm_cart_for(_port, Goods.STONE).hands = 0
	_show()
	assert_int(_shown(_map.deposits[0])).is_equal(1)
	assert_int(_shown(_map.deposits[1])).is_equal(DepositDisplay.TRAINEES)
	assert_bool(_deposits.node_for(_map.deposits[2]).workers().is_away()).is_true()


func _shown(deposit: Deposit) -> int:
	return _deposits.node_for(deposit).workers().find_children(
		"*", "MeshInstance3D", true, false
	).filter(func(mesh: MeshInstance3D) -> bool: return mesh.visible).size()


func _show(viewer: int = VIEWER) -> void:
	_deposits.show_view(PlayerView.capture(_state, viewer))
