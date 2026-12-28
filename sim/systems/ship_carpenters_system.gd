class_name ShipCarpentersSystem
extends GameSystem
## Charpentiers du bord : avec cette compétence, un navire qui n'a ni tiré ni été touché depuis un
## moment se répare seul, où qu'il soit, sans dépasser une part de sa coque.


func tick(state: Match, delta: float) -> void:
	var balance: Balance = state.balance
	for ship: Ship in state.ships.values():
		if (
			balance.skill_bonus(ship.owner_id, &"ship_carpenters") == 0
			or ship.calm_time < balance.ship_carpenters_wait
			or ship.hull <= 0.0 or ship.last_stand > 0.0 or ship.is_out_of_combat()
		):
			continue
		var limit: float = balance.max_hull_of(ship) * balance.ship_carpenters_share
		if ship.hull < limit:
			ship.hull = minf(ship.hull + balance.ship_carpenters_speed * delta, limit)
