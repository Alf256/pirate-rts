class_name ShipUpgradeSystem
extends GameSystem
## Le joueur choisit une amélioration à chaque niveau de son navire. L'effet s'applique
## dans `Balance`.

## Un ordre par amélioration, comme pour les modules.
const ORDERS: Dictionary[int, StringName] = {
	ShipUpgrade.HOLD: &"upgrade_whaler_hold",
	ShipUpgrade.WINDWARD: &"upgrade_whaler_windward",
	ShipUpgrade.HARPOON: &"upgrade_whaler_harpoon",
	ShipUpgrade.RAPID_FIRE: &"upgrade_rapid_fire",
	ShipUpgrade.GENEROUS_POWDER: &"upgrade_generous_powder",
	ShipUpgrade.BALLISTICS: &"upgrade_ballistics",
}


static func choose_order(ship_id: int, upgrade: int) -> Order:
	return Order.create(ORDERS[upgrade], [ship_id])


func order_types() -> Array[StringName]:
	return ORDERS.values()


func rejection_for(state: Match, _player_id: int, order: Order) -> String:
	if order.ship_ids.size() != 1:
		return "Il faut choisir un seul navire"
	var ship: Ship = state.ships[order.ship_ids[0]]
	if ORDERS.find_key(order.type) not in ShipUpgrade.choices(ship):
		return (
			"Un baleinier a ses propres améliorations" if ship.ship_class == ShipClass.WHALER
			else "Une pirogue n'a pas de canon à améliorer" if ship.is_pirogue()
			else "Seul un baleinier a ces améliorations"
		)
	if ShipUpgrade.open_count(ship) == 0:
		return "Il lui faut un niveau de plus"
	return ""


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	state.ships[order.ship_ids[0]].upgrades.append(ORDERS.find_key(order.type) as int)
