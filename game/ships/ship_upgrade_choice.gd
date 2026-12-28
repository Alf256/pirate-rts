class_name ShipUpgradeChoice
extends HBoxContainer
## Les trois améliorations qu'un navire peut prendre à chaque niveau : celles du combat, ou
## celles du baleinier. Caché tant qu'il n'a pas de choix à faire.

signal order_given(order: Order)

const BUTTON_SCENE: PackedScene = preload("res://game/control_bar/bar_button.tscn")
const BUTTON_WIDTH: float = 86.0
const ICONS: Dictionary[int, Texture2D] = {
	ShipUpgrade.HOLD: preload("res://assets/hud/modules/large_hold.svg"),
	ShipUpgrade.WINDWARD: preload("res://assets/hud/modules/reinforced_sails.svg"),
	ShipUpgrade.HARPOON: preload("res://assets/hud/whaleboat.svg"),
	ShipUpgrade.RAPID_FIRE: preload("res://assets/hud/modules/light_carriages.svg"),
	ShipUpgrade.GENEROUS_POWDER: preload("res://assets/hud/gunpowder.png"),
	ShipUpgrade.BALLISTICS: preload("res://assets/hud/modules/long_guns.svg"),
}


func _init() -> void:
	for _index: int in ShipUpgrade.COMBAT.size():
		var button: ActionButton = BUTTON_SCENE.instantiate()
		button.custom_minimum_size.x = BUTTON_WIDTH
		add_child(button)
		button.chosen.connect(order_given.emit)


func show_ship(ship: Ship, balance: Balance) -> void:
	visible = ShipUpgrade.open_count(ship) > 0
	if visible:
		var upgrades: Array[int] = ShipUpgrade.choices(ship)
		for index: int in get_child_count():
			var button: ActionButton = get_child(index)
			button.visible = index < upgrades.size()
			if button.visible:
				button.show_action(_action(ship, upgrades[index], balance))


static func describe(balance: Balance, upgrade: int) -> String:
	match upgrade:
		ShipUpgrade.HOLD:
			return "%d cargaison de plus" % balance.upgrade_hold
		ShipUpgrade.WINDWARD:
			return "Vitesse %+d %%" % roundi(balance.upgrade_speed * 100.0)
		ShipUpgrade.RAPID_FIRE:
			return "Recharge des canons %+d %%" % roundi((balance.upgrade_gun_reload - 1.0) * 100.0)
		ShipUpgrade.GENEROUS_POWDER:
			return "%d points de plus de chance de toucher à %d unités ou moins" % [
				roundi(balance.upgrade_hit_chance * 100.0), roundi(balance.close_distance)
			]
		ShipUpgrade.BALLISTICS:
			return "%d points de plus de chance de toucher à plus de %d unités" % [
				roundi(balance.upgrade_hit_chance * 100.0), roundi(balance.close_distance)
			]
	return "%d points de plus de chance de harponner" % roundi(balance.upgrade_harpoon * 100.0)


## « Grande cale ×2, Tuer Willy »
static func describe_all(ship: Ship) -> String:
	var parts: PackedStringArray = []
	for upgrade: int in ShipUpgrade.NAMES:
		var count: int = ship.upgrades.count(upgrade)
		if count > 0:
			parts.append(ShipUpgrade.NAMES[upgrade] + (" ×%d" % count if count > 1 else ""))
	return ", ".join(parts)


func _action(ship: Ship, upgrade: int, balance: Balance) -> BarAction:
	var count: int = ship.upgrades.count(upgrade)
	var action := BarAction.create(
		ShipUpgradeSystem.ORDERS[upgrade], ShipUpgrade.NAMES[upgrade], ICONS[upgrade],
		"%s. Gratuit, et vous pouvez reprendre la même à un autre niveau.%s" % [
			describe(balance, upgrade), " Déjà prise %d fois." % count if count > 0 else ""
		],
		ShipUpgradeSystem.choose_order(ship.id, upgrade)
	)
	action.note = "gratuit"
	return action
