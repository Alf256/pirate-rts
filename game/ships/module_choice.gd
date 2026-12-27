class_name ModuleChoice
extends HBoxContainer
## Les modules entre lesquels un navire peut choisir, avec leur prix et leur effet. Près d'un
## arsenal royal, il y a aussi ceux qui en remplacent un autre. Caché s'il n'y a aucun choix.

signal order_given(order: Order)

const BUTTON_SCENE: PackedScene = preload("res://game/control_bar/bar_button.tscn")
const ICONS: Dictionary[int, Texture2D] = {
	ShipModule.LARGE_HOLD: preload("res://assets/hud/modules/large_hold.svg"),
	ShipModule.REINFORCED_SAILS: preload("res://assets/hud/modules/reinforced_sails.svg"),
	ShipModule.GRAPNELS: preload("res://assets/hud/modules/grapnels.svg"),
	ShipModule.LONG_GUNS: preload("res://assets/hud/modules/long_guns.svg"),
	ShipModule.LIGHT_CARRIAGES: preload("res://assets/hud/modules/light_carriages.svg"),
	ShipModule.DOUBLED_HULL: preload("res://assets/hud/modules/doubled_hull.svg"),
	ShipModule.LARGE_RUDDER: preload("res://assets/hud/modules/large_rudder.svg"),
}
## Ce que change chaque valeur, selon qu'elle augmente ou diminue.
const EFFECTS: Dictionary[StringName, String] = {
	&"speed": "vitesse",
	&"gun_reach": "portée des canons", &"gun_reload": "recharge des canons",
	&"hull": "coque", &"turn_rate": "vitesse de virage",
}


## « Vitesse +15 % »
static func describe(balance: Balance, module: int) -> String:
	var parts: PackedStringArray = []
	if module == ShipModule.LARGE_HOLD:
		parts.append("%d cargaison de plus" % balance.large_hold)
	if module == ShipModule.GRAPNELS:
		parts.append("%d points de chance de plus à l'abordage" % roundi(balance.grapnels_boarding_chance * 100.0))
	for stat: StringName in balance.module_effects[module]:
		var change: float = balance.module_effects[module][stat] - 1.0
		parts.append("%s %+d %%" % [EFFECTS[stat], roundi(change * 100.0)])
	return ", ".join(parts)


func show_ship(ship: Ship, view: PlayerView) -> void:
	var faction: int = view.players[view.player_id].faction
	var modules: Array[int] = ShipModule.open_choices(ship, faction)
	if UniqueBuilding.arsenal_level(view.balance(), ship, view.own_ports()) > 0:
		modules.append_array(ShipModule.swaps(ship, faction))
	visible = not modules.is_empty() and not ship.is_raft
	for index: int in range(modules.size(), get_child_count()):
		(get_child(index) as Control).hide()
	while get_child_count() < modules.size():
		var button: ActionButton = BUTTON_SCENE.instantiate()
		add_child(button)
		button.chosen.connect(order_given.emit)
	for index: int in modules.size():
		var shown: ActionButton = get_child(index)
		shown.show()
		shown.show_action(_action(ship, modules[index], view))


func _action(ship: Ship, module: int, view: PlayerView) -> BarAction:
	var balance: Balance = view.balance()
	var faction: int = view.players[view.player_id].faction
	var is_swap: bool = module in ShipModule.swaps(ship, faction)
	var rule: String = "Un seul module par niveau : seul un arsenal royal peut en changer."
	if is_swap:
		var old: int = ship.modules[ShipModule.replaced_index(ship, module, faction)]
		rule = "À la place de : %s, qui est perdu." % ShipModule.NAMES[old]
	var action := BarAction.create(
		ModuleSystem.ORDERS[module], ShipModule.NAMES[module], ICONS[module],
		"%s. %s" % [describe(balance, module), rule], ModuleSystem.install_order(ship.id, module)
	)
	var port: Port = ModuleSystem.port_near(balance, ship, view.own_ports())
	action.ask_price(
		ModuleSystem.price(balance, ship, module, view.own_ports(), faction), view, port
	)
	if is_swap:
		var refusal: String = ModuleSystem.swap_refusal(balance, ship, module, faction)
		action.refusal = action.refusal if refusal.is_empty() else refusal
	if port == null:
		action.refusal = "Approchez-le d'un de vos ports"
	return action
