class_name WeaponSystem
extends GameSystem
## Change l'arme d'une unité de soldats près d'un port de son propriétaire, contre des
## ressources. L'unité garde son expérience. L'effet de l'arme est dans `Balance`.

## Un ordre par arme. La cible est l'unité.
const ORDERS: Dictionary[int, StringName] = {
	SoldiersWeapon.MUSKET: &"equip_musket",
	SoldiersWeapon.GRENADES: &"equip_grenades",
	SoldiersWeapon.ARQUEBUS: &"equip_arquebus",
	SoldiersWeapon.SWORD: &"equip_sword",
	SoldiersWeapon.LONG_RIFLE: &"equip_long_rifle",
	SoldiersWeapon.SABRE: &"equip_sabre",
}


static func equip_order(soldiers_id: int, weapon: int) -> Order:
	return Order.create(ORDERS[weapon], [], Vector2.ZERO, soldiers_id)


## Un de ces ports qui peut armer cette unité, ou null.
static func port_near(balance: Balance, soldiers: Soldiers, ports: Array[Port]) -> Port:
	for port: Port in ports:
		if port.position.distance_to(soldiers.position) <= balance.soldiers_refill_range:
			return port
	return null


func order_types() -> Array[StringName]:
	return ORDERS.values()


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	var soldiers: Soldiers = state.soldiers.get(order.target_id)
	if soldiers == null or soldiers.owner_id != player_id:
		return "Ces soldats ne sont pas à vous"
	if soldiers.is_aboard():
		return "Ces soldats sont en mer : débarque-les d'abord"
	var weapon: int = ORDERS.find_key(order.type)
	if weapon not in SoldiersWeapon.of_faction(state.players[player_id].faction):
		return "Un autre camp est seul à porter cette arme"
	if soldiers.weapon == weapon:
		return "Ces soldats portent déjà cette arme"
	var ports: Array[Port] = state.ports_of(player_id)
	if port_near(state.balance, soldiers, ports) == null:
		return "Ces soldats doivent être près d'un de vos ports"
	var lacking: Dictionary[int, int] = Cost.missing(ports, state.balance.weapon_cost[weapon])
	return "" if lacking.is_empty() else "Il manque %s" % Cost.text(lacking)


func apply_order(state: Match, player_id: int, order: Order) -> void:
	var soldiers: Soldiers = state.soldiers[order.target_id]
	var port: Port = port_near(state.balance, soldiers, state.ports_of(player_id))
	soldiers.weapon = ORDERS.find_key(order.type)
	Cost.take(state.ports_of(player_id, port.id), state.balance.weapon_cost[soldiers.weapon])
	# Le temps de la prendre en main : changer ne fait pas tirer plus tôt.
	soldiers.reload = maxf(soldiers.reload, state.balance.soldiers_reload_time_of(soldiers))
