class_name TestBalance
extends RefCounted


## Réglages où tous les types de navires se valent : pour tester une règle commune.
## Leurs différences sont testées dans ship_type_test. Un abordage y réussit toujours.
static func same_ships() -> Balance:
	var balance := Balance.new()
	for type: int in ShipType.ALL:
		balance.ship_stats[type] = ShipStats.new()
	return sure_boarding(balance)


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


## Chaque boulet touche, avec les mêmes dégâts à toute distance : le tirage au sort est testé
## dans broadside_test.
static func sure_shots(balance: Balance) -> Balance:
	balance.hit_chance_base = 1.0
	balance.hit_bad_distance = 1.0
	for gun: GunStats in balance.gun_stats.values():
		gun.near_damage = 1.0
		gun.far_damage = 1.0
	return balance


## Un abordage mené à son terme réussit toujours : le tirage au sort est testé dans
## boarding_chance_test.
static func sure_boarding(balance: Balance) -> Balance:
	balance.boarding_chance_min = 1.0
	balance.boarding_chance_max = 1.0
	return balance


## Dégâts d'une bordée de ce navire si chaque boulet touche.
static func volley(balance: Balance, ship: Ship = Ship.new()) -> float:
	return balance.broadside_of(ship)[GunType.SHORT] * balance.shot_damage
