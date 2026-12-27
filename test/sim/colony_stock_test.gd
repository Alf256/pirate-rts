extends GdUnitTestSuite
## Un stock par colonie : le joueur 1, français, a une colonie vide et une autre où tout
## abonde. Aucun prix de la première ne se paie avec le stock de la seconde.

const PLAYER_ID: int = 1
const PLENTY: int = 30

var _balance: Balance
var _simulation: Simulation
var _state: Match
var _poor: Port
var _rich: Port
var _ship: Ship


func before_test() -> void:
	var map: SeaMap = CaribbeanMap.create()
	_balance = Balance.new()
	_balance.storm_count = 0
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.SPANISH], map.start_positions.slice(0, 2), 1000, map,
		map.start_ports.slice(0, 2)
	), _balance)
	_state = _simulation._state
	_poor = _state.ports_of(PLAYER_ID)[0]
	_rich = _state.ports_of(2)[0]
	_state.transfer_port(_rich, PLAYER_ID)
	_state.players[PLAYER_ID].max_ships = 6
	_poor.add_building(Building.SAWMILL, _poor.position + Vector2(-25, 0))
	_poor.add_building(Building.FORT, _poor.position)
	_ship = _state.ships[1]
	_ship.position = _poor.position
	_simulation.advance(Simulation.STEP)
	_poor.stockpile = {}
	_rich.stockpile = _plenty()


func test_no_price_is_paid_with_the_stock_of_another_colony() -> void:
	var small: Ship = _state.add_ship(PLAYER_ID, _poor.position, 0.0, ShipClass.SMALL)
	small.experience = _balance.class_experience
	_ship.level = 2
	_ship.hull -= 60.0
	_poor.building_damage[0] = 30.0
	var unit: Soldiers = _state.add_soldiers(
		PLAYER_ID, _state.land.nearest_walkable(_poor.position, 30.0)
	)
	unit.count = 3
	var place: Vector2 = TestMaps.free_place(
		_balance, _state.map, _state.felled, _poor.position, _poor.taken_places([]), Building.TOWER
	)
	var orders: Dictionary[String, Order] = {
		"navire": ConstructionSystem.build_order(_poor.id),
		"bâtiment": BuildingSystem.build_order(_poor.id, Building.TOWER, place),
		"exploitation": OpeningSystem.open_order(_poor.id, _poor.harvestable[0]),
		"amélioration": UpgradeSystem.port_order(_poor.id),
		"réparation d'un bâtiment": BuildingRepairSystem.repair_order(_poor.id, _poor.building_places[0]),
		"recrue": SoldiersSystem.recruit_order(_poor.id),
		"renfort": LandCombatSystem.refill_order(unit.id),
		"module": ModuleSystem.install_order(_ship.id, ShipModule.open_choices(_ship, Faction.FRENCH)[0]),
		"classe": ShipClassSystem.choose_order(small.id, ShipClass.FRIGATE),
		"réparation d'un navire": RepairSystem.repair_order([_ship.id]),
	}
	for price: String in orders:
		assert_str("%s : %s" % [price, _simulation.submit(PLAYER_ID, orders[price])]).contains(
			"%s : Il manque" % price
		)
	assert_dict(_rich.stockpile).is_equal(_plenty())
	for price: String in orders:
		_poor.stockpile = _plenty()
		assert_str("%s : %s" % [price, _simulation.submit(PLAYER_ID, orders[price])]).is_equal(
			"%s : " % price
		)
	assert_dict(_rich.stockpile).is_equal(_plenty())


func _plenty() -> Dictionary[int, int]:
	var stock: Dictionary[int, int] = {}
	for goods: int in Goods.ALL:
		stock[goods] = PLENTY
	return stock
