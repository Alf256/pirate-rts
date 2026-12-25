class_name ShipClassChoice
extends HBoxContainer
## Les quatre classes qu'un petit navire peut prendre, avec leur prix et leur effet.
## Caché tant qu'il manque de l'expérience.

signal order_given(order: Order)

const BUTTON_SCENE: PackedScene = preload("res://game/control_bar/action_button.tscn")
const ICONS: Dictionary[int, Texture2D] = {
	ShipClass.FRIGATE: preload("res://assets/hud/portraits/ship_french.jpg"),
	ShipClass.GALLEON: preload("res://assets/hud/portraits/ship_spanish.jpg"),
	ShipClass.SHIP_OF_THE_LINE: preload("res://assets/hud/portraits/ship_english.jpg"),
	ShipClass.WHALER: preload("res://assets/hud/portraits/ship_pirate.jpg"),
}
## Trois ressources à payer demandent un bouton plus large.
const BUTTON_WIDTH: float = 86.0
## Un nom entier déborderait du bouton.
const SHORT_NAMES: Dictionary[int, String] = {ShipClass.SHIP_OF_THE_LINE: "Vaisseau"}
const ROLES: Dictionary[int, String] = {
	ShipClass.FRIGATE: "Rapide, vire bien et tire loin : elle chasse et choisit ses combats",
	ShipClass.GALLEON: "Solide et lent, pour le commerce",
	ShipClass.SHIP_OF_THE_LINE: "La plus grosse coque et les plus gros tirs, mais très lent",
	ShipClass.WHALER: "Le seul qui chassera la baleine. Peu armé",
}


func _init() -> void:
	for ship_class: int in ShipClass.CHOICES:
		var button: ActionButton = BUTTON_SCENE.instantiate()
		button.custom_minimum_size.x = BUTTON_WIDTH
		add_child(button)
		button.chosen.connect(order_given.emit)


func show_ship(ship: Ship, view: PlayerView) -> void:
	visible = (
		ship.ship_class == ShipClass.SMALL
		and ShipClassSystem.missing_experience(view.balance(), ship) == 0
	)
	if visible:
		for index: int in ShipClass.CHOICES.size():
			(get_child(index) as ActionButton).show_action(
				_action(ship, ShipClass.CHOICES[index], view)
			)


## « Coque 180, vitesse 13, 2 cargaisons, tirs normaux »
static func describe(balance: Balance, ship_class: int) -> String:
	var stats: ShipStats = balance.class_stats[ship_class]
	return "Coque %d, vitesse %d, %d cargaison%s, tirs %s" % [
		roundi(balance.max_hull * stats.hull), roundi(balance.ship_speed * stats.speed), stats.holds,
		"s" if stats.holds > 1 else "",
		"normaux" if is_equal_approx(stats.shot_damage, 1.0)
		else "%+d %%" % roundi((stats.shot_damage - 1.0) * 100.0),
	]


func _action(ship: Ship, ship_class: int, view: PlayerView) -> BarAction:
	var balance: Balance = view.balance()
	var action := BarAction.create(
		ShipClassSystem.ORDERS[ship_class],
		SHORT_NAMES.get(ship_class, ShipClass.NAMES[ship_class]), ICONS[ship_class],
		"%s. %s.\n%s. Le choix est définitif." % [
			ShipClass.NAMES[ship_class], ROLES[ship_class], describe(balance, ship_class)
		],
		ShipClassSystem.choose_order(ship.id, ship_class)
	)
	action.ask_price(balance.class_cost, view)
	if ModuleSystem.port_near(balance, ship, view.own_ports()) == null:
		action.refusal = "Approche-le d'un de tes ports"
	return action
