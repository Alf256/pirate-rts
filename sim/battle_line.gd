class_name BattleLine
extends RefCounted
## Ligne de bataille : avec cette compétence, des navires armés d'un même joueur qui se tiennent
## près l'un de l'autre rechargent plus vite.


## Ce qui multiplie le temps de recharge de ce navire en ce moment.
static func reload_factor(state: Match, ship: Ship) -> float:
	var factor: float = state.balance.skill_factor(ship.owner_id, &"line_reload")
	return factor if factor != 1.0 and is_formed(state.balance, state.ships, ship) else 1.0


## Vrai si assez de navires sont autour de lui, lui compris. Le client s'en sert aussi.
static func is_formed(balance: Balance, ships: Dictionary[int, Ship], ship: Ship) -> bool:
	return ships.values().filter(func(other: Ship) -> bool:
		return (
			other.owner_id == ship.owner_id and not other.guns.is_empty()
			and not other.is_out_of_combat()
			and other.position.distance_to(ship.position) <= balance.battle_line_distance
		)
	).size() >= balance.battle_line_ships
