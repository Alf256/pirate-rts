class_name TestBalance
extends RefCounted


## Réglages où tous les types de navires se valent : pour tester une règle commune.
## Leurs différences sont testées dans ship_type_test.
static func same_ships() -> Balance:
	var balance := Balance.new()
	for type: int in ShipType.ALL:
		balance.ship_stats[type] = ShipStats.new()
	return balance
