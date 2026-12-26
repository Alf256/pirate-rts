class_name WhalerUpgradeSystem
extends GameSystem
## Le joueur choisit une amélioration à chaque niveau de son baleinier. L'effet s'applique
## dans `Balance`.

## Un ordre par amélioration, comme pour les modules.
const ORDERS: Dictionary[int, StringName] = {
	WhalerUpgrade.HOLD: &"upgrade_whaler_hold",
	WhalerUpgrade.WINDWARD: &"upgrade_whaler_windward",
	WhalerUpgrade.HARPOON: &"upgrade_whaler_harpoon",
}


static func choose_order(ship_id: int, upgrade: int) -> Order:
	return Order.create(ORDERS[upgrade], [ship_id])


func order_types() -> Array[StringName]:
	return ORDERS.values()


func rejection_for(state: Match, _player_id: int, order: Order) -> String:
	if order.ship_ids.size() != 1:
		return "Il faut choisir un seul navire"
	var ship: Ship = state.ships[order.ship_ids[0]]
	if ship.ship_class != ShipClass.WHALER:
		return "Seul un baleinier a ces améliorations"
	if WhalerUpgrade.open_count(ship) == 0:
		return "Il lui faut un niveau de plus"
	return ""


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	state.ships[order.ship_ids[0]].upgrades.append(ORDERS.find_key(order.type) as int)
