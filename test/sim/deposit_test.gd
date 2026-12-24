extends GdUnitTestSuite
## Vérifie que la carte donne à chaque port de quoi récolter.

var _map: SeaMap
var _harvest_range: float


func before() -> void:
	_map = CaribbeanMap.create()
	_harvest_range = Balance.new().harvest_range


func test_every_port_has_one_or_two_different_goods_in_range() -> void:
	for port: Vector2 in _map.port_sites + _map.start_ports:
		var goods: Array[int] = _goods_around(port)
		assert_int(goods.size()).is_between(1, 2)
		for kind: int in goods:
			assert_int(goods.count(kind)).is_equal(1)


## Le bois vient des arbres, testés avec la forêt.
func test_every_start_port_can_build_a_ship_and_export() -> void:
	for port: Vector2 in _map.start_ports:
		var goods: Array[int] = _goods_around(port)
		assert_array(goods).contains([Goods.RUM])
		assert_bool(Goods.GOLD in goods or Goods.FURS in goods).is_true()


func test_deposits_are_on_land_and_within_reach_of_a_single_port() -> void:
	for deposit: Deposit in _map.deposits:
		assert_bool(_map.is_land(deposit.position)).is_true()
		var ports: Array = (_map.port_sites + _map.start_ports).filter(
			func(port: Vector2) -> bool:
				return port.distance_to(deposit.position) <= _harvest_range
		)
		assert_int(ports.size()).is_equal(1)


func _goods_around(port: Vector2) -> Array[int]:
	var goods: Array[int] = []
	for deposit: Deposit in _map.deposits_within(port, _harvest_range):
		goods.append(deposit.goods)
	return goods
