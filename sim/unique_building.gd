class_name UniqueBuilding
extends RefCounted
## Effet des bâtiments que chaque camp est seul à construire. Il dépend de leur niveau et
## profite à qui tient le port, même s'il l'a pris.
## Maison des fourrures : chaque fourrure exportée rapporte plus. Mission : les colons de son port
## récoltent l'or plus vite. Taverne : un navire réparé dans son port repart avec un
## équipage reposé, qui aborde plus vite jusqu'à sa prochaine prise.
## Arsenal royal : un module coûte moins cher et peut se changer. Hôtel des monnaies : de
## l'or remplace ce qui manque dans un prix. Phare des naufrageurs : il voit les navires au
## loin et ralentit ceux des ennemis.


## Points que rapporte cette cargaison à l'export. La meilleure maison des
## fourrures du joueur compte, où que la fourrure ait été chargée.
static func export_points(state: Match, player_id: int, goods: int) -> int:
	var level: int = 0
	if goods == Goods.FURS:
		for port: Port in state.ports_of(player_id):
			level = maxi(level, port.building_level(Building.FUR_HOUSE))
	return state.balance.export_points + state.balance.skill_bonus(player_id, &"points") + (
		state.balance.fur_house_points[level - 1] if level > 0 else 0
	)


## Part de vitesse gagnée par les colons de ce port sur cette ressource.
static func harvest_speed(balance: Balance, port: Port, goods: int) -> float:
	var level: int = port.building_level(Building.MISSION)
	return balance.mission_gold_speed[level - 1] if goods == Goods.GOLD and level > 0 else 0.0


## À la fin d'une réparation dans ce port.
static func rest_crew(ship: Ship, port: Port) -> void:
	ship.crew_rest = maxi(ship.crew_rest, port.building_level(Building.TAVERN))


static func boarding_time(balance: Balance, ship: Ship) -> float:
	return balance.boarding_time_of(ship) / (1.0 + boarding_speed(balance, ship))


## Part de vitesse gagnée à l'abordage par un équipage reposé, ou 0.
static func boarding_speed(balance: Balance, ship: Ship) -> float:
	return balance.tavern_boarding_speed[ship.crew_rest - 1] if ship.crew_rest > 0 else 0.0


## Niveau du meilleur arsenal royal qui peut équiper ce navire, ou 0.
static func arsenal_level(balance: Balance, ship: Ship, ports: Array[Port]) -> int:
	var level: int = 0
	for port: Port in ports:
		if port.position.distance_to(ship.position) <= balance.port_repair_range:
			level = maxi(level, port.building_level(Building.ROYAL_ARSENAL))
	return level


## Prix d'un module dans un arsenal de ce niveau. Il baisse par la ressource la plus
## demandée, sans jamais devenir gratuit.
static func module_price(
	balance: Balance, price: Dictionary[int, int], arsenal: int
) -> Dictionary[int, int]:
	var reduced: Dictionary[int, int] = price.duplicate()
	if arsenal == 0:
		return reduced
	for unit: int in mini(balance.royal_arsenal_discount[arsenal - 1], Cost.units(price) - 1):
		var most: int = reduced.find_key(reduced.values().max())
		reduced[most] -= 1
		if reduced[most] == 0:
			reduced.erase(most)
	return reduced


## Ressources manquantes que remplace 1 or dans un prix payé par ces ports, tous au même
## joueur. 0 sans hôtel des monnaies, sauf chez les pirates.
static func gold_worth(balance: Balance, ports: Array[Port]) -> int:
	var level: int = 0
	for port: Port in ports:
		level = maxi(level, port.building_level(Building.MINT))
	if level > 0:
		return balance.mint_gold_worth[level - 1]
	return 0 if ports.is_empty() else balance.gold_worth_of(ports[0].owner_id)


## Place sur la carte du phare de ce port, puis sa portée, qui vaut 0 s'il n'en a pas.
static func light_of(balance: Balance, port: Port) -> Vector3:
	var index: int = port.buildings.find(Building.WRECKERS_LIGHT)
	if index < 0:
		return Vector3.ZERO
	var place: Vector2 = port.building_places[index]
	return Vector3(
		place.x, place.y, balance.wreckers_light_range[port.building_levels[index] - 1]
	)


## Vrai si le phare de ce port éclaire ce point. `beyond` s'ajoute à sa portée.
static func is_lit(balance: Balance, port: Port, point: Vector2, beyond: float = 0.0) -> bool:
	var light: Vector3 = light_of(balance, port)
	return light.z > 0.0 and Vector2(light.x, light.y).distance_to(point) <= light.z + beyond


## Vrai si le phare d'un ennemi ralentit ce navire. Deux phares ne le ralentissent pas
## davantage.
static func is_slowed(balance: Balance, ports: Dictionary[int, Port], ship: Ship) -> bool:
	return ports.values().any(func(port: Port) -> bool:
		return port.owner_id != ship.owner_id and is_lit(balance, port, ship.position)
	)
