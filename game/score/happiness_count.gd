class_name HappinessCount
extends HBoxContainer
## Le bonheur du joueur dans la barre du haut. Au survol : le prochain point et ce qui le
## retarde. Pâle quand un chantier l'arrête. Rien pour un autre camp.

const HALTED_ALPHA: float = 0.45

@onready var _icon: TextureRect = $Icon
@onready var _points: Label = $Points


func show_view(view: PlayerView) -> void:
	var own: Player = view.players[view.player_id]
	visible = own.faction == Faction.ISLANDER
	if not visible:
		return
	_points.text = str(own.happiness.points)
	_icon.modulate.a = (
		HALTED_ALPHA if Happiness.is_halted(view.worksites, view.player_id) else 1.0
	)
	tooltip_text = describe(view)


static func describe(view: PlayerView) -> String:
	var balance: Balance = view.balance()
	var happiness: Happiness = view.players[view.player_id].happiness
	var workplaces: int = Happiness.workplaces(
		balance, view.time, view.farm_carts, view.player_id
	)
	var needed: float = Happiness.wait_time(balance, workplaces)
	var lines: PackedStringArray = ["Bonheur : %d" % happiness.points]
	if Happiness.is_halted(view.worksites, view.player_id):
		lines.append("À l'arrêt : un chantier est en cours")
	else:
		lines.append("Prochain point dans %s" % Countdown.text(needed - happiness.waited))
	lines.append("Attente : %s par point" % Countdown.text(needed))
	if workplaces > 0:
		lines.append("dont %s pour %d exploitation%s au travail" % [
			Countdown.text(needed - balance.happiness_time), workplaces,
			"s" if workplaces > 1 else "",
		])
	return "\n".join(lines)
