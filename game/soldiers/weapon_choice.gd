class_name WeaponChoice
extends HBoxContainer
## Les armes que des soldats choisis peuvent prendre à la caserne, avec leur prix et ce
## qu'elles changent. Un bouton vaut pour toutes les unités qui portent l'autre arme.

signal order_given(order: Order)

const BUTTON_SCENE: PackedScene = preload("res://game/control_bar/action_button.tscn")
const ICONS: Dictionary[int, Texture2D] = {
	SoldiersWeapon.MUSKET: preload("res://assets/hud/weapons/musket.svg"),
	SoldiersWeapon.GRENADES: preload("res://assets/hud/weapons/grenades.svg"),
	SoldiersWeapon.ARQUEBUS: preload("res://assets/hud/weapons/arquebus.svg"),
	SoldiersWeapon.SWORD: preload("res://assets/hud/weapons/sword.svg"),
	SoldiersWeapon.LONG_RIFLE: preload("res://assets/hud/weapons/long_rifle.svg"),
	SoldiersWeapon.SABRE: preload("res://assets/hud/weapons/sabre.svg"),
	SoldiersWeapon.CANNON: preload("res://assets/hud/weapons/cannon.svg"),
	SoldiersWeapon.PIKE: preload("res://assets/hud/weapons/pike.svg"),
	SoldiersWeapon.POWDER_BARREL: preload("res://assets/hud/weapons/powder_barrel.svg"),
}
const USES: Dictionary[int, String] = {
	SoldiersWeapon.MUSKET: "À distance, bon partout",
	SoldiersWeapon.GRENADES: "De près, redoutable contre les bâtiments et les navires",
	SoldiersWeapon.ARQUEBUS: "À distance, coups rares mais puissants",
	SoldiersWeapon.SWORD: "Au contact, le plus meurtrier ; rien contre un navire",
	SoldiersWeapon.LONG_RIFLE: "Tire de plus loin que toutes les autres, mais lentement",
	SoldiersWeapon.SABRE: "Au contact, course rapide ; rien contre un navire",
	SoldiersWeapon.CANNON: "Le plus loin, terrible contre bâtiments et navires ; lent, et faible de près",
	SoldiersWeapon.PIKE: "Au contact, solides, deux fois plus forts contre épées et sabres ; lents",
	SoldiersWeapon.POWDER_BARREL: "Posent contre un bâtiment un baril qui explose après 3 secondes ; rapides, faibles au combat",
}

var _units: Array[Soldiers] = []
var _view: PlayerView


func show_units(units: Array[Soldiers], view: PlayerView) -> void:
	_units = units
	_view = view
	var weapons: Array[int] = SoldiersWeapon.of_faction(view.players[view.player_id].faction)
	while get_child_count() < weapons.size():
		var button: ActionButton = BUTTON_SCENE.instantiate()
		add_child(button)
		button.pressed.connect(_equip.bind(get_child_count() - 1))
	for index: int in weapons.size():
		var button: ActionButton = get_child(index)
		var taking: Array[Soldiers] = without(weapons[index], _units)
		button.visible = not taking.is_empty()
		if button.visible:
			button.show_action(action_for(weapons[index], taking, _view))


func button_for(weapon: int) -> ActionButton:
	for button: ActionButton in get_children():
		if button.visible and button.key() == WeaponSystem.ORDERS[weapon]:
			return button
	return null


## Celles qui peuvent prendre cette arme. Une unité spéciale garde la sienne.
static func without(weapon: int, units: Array[Soldiers]) -> Array[Soldiers]:
	return units.filter(func(unit: Soldiers) -> bool:
		return unit.weapon != weapon and not SoldiersWeapon.is_special(unit.weapon)
	)


## Celles qui sont à côté d'une caserne du joueur.
static func _at_barracks(units: Array[Soldiers], view: PlayerView) -> Array[Soldiers]:
	return units.filter(func(unit: Soldiers) -> bool:
		return Barracks.port_near(view.balance(), unit, view.own_ports()) != null
	)


## `taking` : les unités qui prendraient cette arme.
static func action_for(weapon: int, taking: Array[Soldiers], view: PlayerView) -> BarAction:
	var balance: Balance = view.balance()
	var action := BarAction.create(
		WeaponSystem.ORDERS[weapon], SoldiersWeapon.NAMES[weapon], ICONS[weapon],
		"%s.\n%s" % [USES[weapon], describe(balance, weapon)],
		WeaponSystem.equip_order(0 if taking.is_empty() else taking[0].id, weapon)
	)
	var ready: Array[Soldiers] = _at_barracks(taking, view)
	var price: Dictionary[int, int] = {}
	for goods: int in balance.weapon_cost[weapon]:
		price[goods] = balance.weapon_cost[weapon][goods] * maxi(ready.size(), 1)
	action.ask_price(price, view)
	if ready.is_empty():
		action.refusal = "Approche-les d'une de tes casernes"
	return action


## « Portée 12, une attaque toutes les 5 s »
static func describe(balance: Balance, weapon: int) -> String:
	var unit := Soldiers.new()
	unit.weapon = weapon
	return "Portée %d, une attaque toutes les %s s, marche à %s" % [
		roundi(balance.soldiers_range_of(unit)),
		String.num(balance.soldiers_reload_time_of(unit), 1).trim_suffix(".0").replace(".", ","),
		String.num(balance.soldiers_speed_of(unit), 1).trim_suffix(".0").replace(".", ","),
	]


func _equip(index: int) -> void:
	var weapon: int = SoldiersWeapon.of_faction(_view.players[_view.player_id].faction)[index]
	for unit: Soldiers in _at_barracks(without(weapon, _units), _view):
		order_given.emit(WeaponSystem.equip_order(unit.id, weapon))
