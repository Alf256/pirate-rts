class_name TestMaps
extends RefCounted
## Cartes simples, pour jouer une règle sans la géographie.


## Mer sans île où chacun de ces ports a toutes ces ressources à portée.
static func open_sea_with(goods: Array[int], ports: Array[Vector2]) -> SeaMap:
	var map := SeaMap.open_sea()
	for port: Vector2 in ports:
		for kind: int in goods:
			map.deposits.append(Deposit.create(kind, port))
	return map
