class_name LastStandSystem
extends GameSystem
## Jusqu'au dernier homme : avec cette compétence, un navire dont la coque est vide flotte et tire
## encore quelques secondes. Rien ne le touche, ne l'aborde ni ne le sauve, puis il coule. Passe
## juste avant `SinkingSystem`.

## Ce qui reste de coque à un navire perdu, le temps qu'il coule.
const LAST_PLANK: float = 1.0


func tick(state: Match, delta: float) -> void:
	for ship: Ship in state.ships.values():
		if ship.last_stand > 0.0:
			ship.last_stand = maxf(ship.last_stand - delta, 0.0)
			ship.hull = LAST_PLANK if ship.last_stand > 0.0 else 0.0
		elif ship.hull <= 0.0:
			ship.last_stand = state.balance.skill_bonus(ship.owner_id, &"last_stand")
			if ship.last_stand > 0.0:
				ship.hull = LAST_PLANK
