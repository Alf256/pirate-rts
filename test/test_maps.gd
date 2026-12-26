class_name TestMaps
extends RefCounted
## Cartes simples, pour jouer une règle sans la géographie.

const GROVE: Vector2 = Vector2(0.0, 30.0)
## Caserne d'un port, à l'opposé des bosquets.
const BARRACKS_OFFSET: Vector2 = Vector2(0.0, -15.0)


## Mer sans île où chacun de ces ports a toutes ces ressources à portée. Pour le
## bois, un bosquet au sud du port.
static func open_sea_with(goods: Array[int], ports: Array[Vector2]) -> SeaMap:
	var map := SeaMap.open_sea()
	for port: Vector2 in ports:
		for kind: int in goods:
			if kind == Goods.WOOD:
				plant(map, port + GROVE)
			else:
				map.deposits.append(Deposit.create(kind, port))
	return map


## Plante `count` arbres en ligne, vers l'est à partir de `start`.
static func plant(map: SeaMap, start: Vector2, count: int = 60) -> void:
	for index: int in count:
		map.planted.append(start + Vector2(index * 0.5, 0.0))


## Place où ce port peut bâtir sur une mer sans île ; une par rang, entre ses extensions.
static func building_place(port: Vector2, rank: int) -> Vector2:
	return port + Vector2.from_angle(TAU * (rank + 0.5) / 8.0) * (20.0 if rank < 8 else 30.0)


## Donne une caserne à chaque port, pour tester la suite.
static func add_barracks(state: Match) -> void:
	for port: Port in state.ports.values():
		port.add_building(
			Building.BARRACKS[state.players[port.owner_id].faction],
			port.position + BARRACKS_OFFSET
		)


## Première place où ce port peut bâtir, ou null.
static func free_place(
	balance: Balance, map: SeaMap, felled: Dictionary[int, bool], port: Vector2,
	taken: PackedVector2Array, building: int
) -> Variant:
	for place: Vector2 in places_around(port, balance.building_reach(building)):
		if BuildingGround.rejection_for(
			balance, map, felled, port, taken, building, place
		).is_empty():
			return place
	return null


## Points serrés autour d'un port, du plus proche au plus éloigné.
static func places_around(port: Vector2, reach: float) -> PackedVector2Array:
	var places: PackedVector2Array = []
	for distance: int in range(6, int(reach)):
		for angle: int in 24:
			places.append(port + Vector2.from_angle(TAU * angle / 24.0) * distance)
	return places


## Bâtit toutes les exploitations et y envoie les colons, pour tester la suite.
static func open_everything(simulation: Simulation) -> void:
	for port: Port in simulation._state.ports.values():
		port.opened = port.harvestable.filter(
			func(goods: int) -> bool: return goods != Goods.WOOD
		)
	for unit: Settlers in simulation._state.settlers.values():
		var harvestable: Array[int] = simulation._state.ports[unit.port_id].harvestable
		if not harvestable.is_empty() and unit.goods != harvestable[0]:
			unit.goods = harvestable[0]
			unit.turn_back()
