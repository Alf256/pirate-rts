class_name UniqueBuilding
extends RefCounted
## Effet du bâtiment que chaque camp est seul à construire. Il dépend de son niveau.
## Maison des fourrures : chaque fourrure exportée rapporte plus. Mission : les colons de son port
## récoltent l'or plus vite. Taverne : un navire réparé dans son port repart avec un
## équipage reposé, qui aborde plus vite jusqu'à sa prochaine prise.


## Points que rapporte cette cargaison à l'export. La meilleure maison des
## fourrures du joueur compte, où que la fourrure ait été chargée.
static func export_points(state: Match, player_id: int, goods: int) -> int:
	var level: int = 0
	if goods == Goods.FURS:
		for port: Port in state.ports_of(player_id):
			level = maxi(level, port.building_level(Building.FUR_HOUSE))
	return state.balance.export_points + (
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
