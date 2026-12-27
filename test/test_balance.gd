class_name TestBalance
extends RefCounted


## Réglages où tous les types de navires et leurs canons se valent : pour tester une règle commune.
## Leurs différences sont testées dans ship_type_test. Un abordage y réussit toujours.
static func same_ships() -> Balance:
	var balance := Balance.new()
	for type: int in ShipType.ALL:
		balance.ship_stats[type] = ShipStats.new()
	balance.gun_damage = {}
	balance.gun_shock = {}
	# Les munitions sont testées dans magazine_test.
	balance.shots_per_gun = 1000000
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
static func volley(balance: Balance, ship: Ship = null) -> float:
	if ship == null:
		ship = Ship.new()
		ship.guns = balance.standard_guns(ship, Faction.FRENCH)
	var damage: float = 0.0
	var guns: Dictionary[int, int] = balance.broadside_of(ship)
	for gun: int in guns:
		damage += guns[gun] * balance.shot_damage * balance.gun_damage.get(gun, 1.0)
	return damage
