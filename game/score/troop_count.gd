class_name TroopCount
extends HBoxContainer
## La troupe de ouistitis du joueur dans la barre du haut : les libres, puis tous. Au survol :
## où sont les autres. Rien pour un autre camp.

@onready var _numbers: Label = $Numbers


func show_view(view: PlayerView) -> void:
	visible = view.faction_of(view.player_id) == Faction.ISLANDER
	if not visible:
		return
	_numbers.text = "%d/%d" % [view.free_marmosets(), _total(view)]
	tooltip_text = describe(view)


static func describe(view: PlayerView) -> String:
	var troop: Troop = view.players[view.player_id].troop
	var free: int = view.free_marmosets()
	var total: int = _total(view)
	return "\n".join([
		"Ouistitis : %d sur %d" % [total, Troop.limit(view.balance(), view.own_ports())],
		"Libres, ils vont aux chantiers : %d" % free,
		"Aux exploitations : %d" % (troop.count - free),
		"Avec les dresseurs : %d" % (total - troop.count),
	])


static func _total(view: PlayerView) -> int:
	return view.players[view.player_id].troop.total(
		view.soldiers, view.marmosets, view.player_id
	)
