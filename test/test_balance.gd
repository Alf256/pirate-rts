class_name TestBalance
extends RefCounted


## Réglages où tous les types de navires se valent : pour tester une règle commune.
## Leurs différences sont testées dans ship_type_test.
static func same_ships() -> Balance:
	var balance := Balance.new()
	for type: int in ShipType.ALL:
		balance.ship_stats[type] = ShipStats.new()
	return balance


## Rien n'est gardé pour la première scierie : cette règle est testée dans sawmill_test.
static func free_wood() -> Balance:
	var balance := Balance.new()
	balance.sawmill_cost = {}
	return balance


## La nuit ne tombe jamais : pour mesurer une production sans son repos, testé dans
## night_rest_test.
static func endless_day(balance: Balance = Balance.new()) -> Balance:
	balance.day_duration = INF
	return balance
