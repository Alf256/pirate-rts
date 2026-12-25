class_name ModuleChoice
extends HBoxContainer
## Les modules entre lesquels un navire peut choisir, avec leur prix et leur effet.
## Caché quand il n'a pas d'emplacement libre.

signal order_given(order: Order)

const BUTTON_SCENE: PackedScene = preload("res://game/control_bar/action_button.tscn")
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
	&"speed": "vitesse", &"boarding_time": "temps d'abordage",
	&"long_shot_range": "portée du tir long", &"wide_shot_reload": "attente du tir large",
	&"hull": "coque", &"turn_rate": "vitesse de virage",
}


## « Vitesse +15 % »
static func describe(balance: Balance, module: int) -> String:
	var parts: PackedStringArray = []
	if module == ShipModule.LARGE_HOLD:
		parts.append("%d cargaison de plus" % balance.large_hold)
	for stat: StringName in balance.module_effects[module]:
		var change: float = balance.module_effects[module][stat] - 1.0
		parts.append("%s %+d %%" % [EFFECTS[stat], roundi(change * 100.0)])
	return ", ".join(parts)


func show_ship(ship: Ship, view: PlayerView) -> void:
	var modules: Array[int] = ShipModule.open_choices(ship, view.players[view.player_id].faction)
	visible = not modules.is_empty() and not ship.is_raft
	while get_child_count() < modules.size():
		var button: ActionButton = BUTTON_SCENE.instantiate()
		add_child(button)
		button.chosen.connect(order_given.emit)
	for index: int in modules.size():
		(get_child(index) as ActionButton).show_action(_action(ship, modules[index], view))


func _action(ship: Ship, module: int, view: PlayerView) -> BarAction:
	var balance: Balance = view.balance()
	var action := BarAction.create(
		ModuleSystem.ORDERS[module], ShipModule.NAMES[module], ICONS[module],
		"%s. Un seul module par niveau, et le choix est définitif." % describe(balance, module),
		ModuleSystem.install_order(ship.id, module)
	)
	action.ask_price(balance.module_cost[module], view)
	if ModuleSystem.port_near(balance, ship, view.own_ports()) == null:
		action.refusal = "Approche-le d'un de tes ports"
	return action
