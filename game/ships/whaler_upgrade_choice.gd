class_name WhalerUpgradeChoice
extends HBoxContainer
## Les trois améliorations qu'un baleinier peut prendre à chaque niveau. Caché tant qu'il
## n'a pas de choix à faire.

signal order_given(order: Order)

const BUTTON_SCENE: PackedScene = preload("res://game/control_bar/action_button.tscn")
const BUTTON_WIDTH: float = 86.0
const ICONS: Dictionary[int, Texture2D] = {
	WhalerUpgrade.HOLD: preload("res://assets/hud/modules/large_hold.svg"),
	WhalerUpgrade.WINDWARD: preload("res://assets/hud/modules/reinforced_sails.svg"),
	WhalerUpgrade.HARPOON: preload("res://assets/hud/whaleboat.svg"),
}


func _init() -> void:
	for upgrade: int in WhalerUpgrade.ALL:
		var button: ActionButton = BUTTON_SCENE.instantiate()
		button.custom_minimum_size.x = BUTTON_WIDTH
		add_child(button)
		button.chosen.connect(order_given.emit)


func show_ship(ship: Ship, balance: Balance) -> void:
	visible = WhalerUpgrade.open_count(ship) > 0
	if visible:
		for index: int in WhalerUpgrade.ALL.size():
			(get_child(index) as ActionButton).show_action(
				_action(ship, WhalerUpgrade.ALL[index], balance)
			)


static func describe(balance: Balance, upgrade: int) -> String:
	match upgrade:
		WhalerUpgrade.HOLD:
			return "%d cargaison de plus" % balance.upgrade_hold
		WhalerUpgrade.WINDWARD:
			return "Vitesse %+d %%" % roundi(balance.upgrade_speed * 100.0)
	return "%d points de plus de chance de harponner" % roundi(balance.upgrade_harpoon * 100.0)


## « Grande cale ×2, Tuer Willy »
static func describe_all(ship: Ship) -> String:
	var parts: PackedStringArray = []
	for upgrade: int in WhalerUpgrade.ALL:
		var count: int = ship.upgrades.count(upgrade)
		if count > 0:
			parts.append(WhalerUpgrade.NAMES[upgrade] + (" ×%d" % count if count > 1 else ""))
	return ", ".join(parts)


func _action(ship: Ship, upgrade: int, balance: Balance) -> BarAction:
	var count: int = ship.upgrades.count(upgrade)
	var action := BarAction.create(
		WhalerUpgradeSystem.ORDERS[upgrade], WhalerUpgrade.NAMES[upgrade], ICONS[upgrade],
		"%s. Gratuit, et vous pouvez reprendre la même à un autre niveau.%s" % [
			describe(balance, upgrade), " Déjà prise %d fois." % count if count > 0 else ""
		],
		WhalerUpgradeSystem.choose_order(ship.id, upgrade)
	)
	action.note = "gratuit"
	return action
