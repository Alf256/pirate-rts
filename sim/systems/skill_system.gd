class_name SkillSystem
extends GameSystem
## Choix d'une spécialité de son camp, puis achat de ses compétences avec des points de
## compétence. Un choix est définitif. Les adversaires n'en savent rien.

## Leur texte nomme la spécialité ou la compétence. La mettre dans la cible la ferait
## prendre pour un navire.
const CHOOSE: StringName = &"choose_specialty"
const LEARN: StringName = &"learn_skill"
## Envoyé au joueur qui gagne des points de compétence.
const POINTS_EARNED: StringName = &"skill_points_earned"


static func specialty_order(specialty: int) -> Order:
	var order: Order = Order.create(CHOOSE)
	order.text = Skill.Specialty.find_key(specialty)
	return order


static func learn_order(skill: Skill) -> Order:
	var order: Order = Order.create(LEARN)
	order.text = skill.id
	return order


## Pourquoi ce joueur ne peut pas acquérir cette compétence, ou "".
static func learn_refusal(balance: Balance, player: Player, skill: Skill) -> String:
	if player.specialty == Skill.Specialty.NONE:
		return "Choisissez d'abord une spécialité"
	if player.specialty not in skill.specialties:
		return "Cette compétence appartient à une autre spécialité"
	if skill.id in player.skills:
		return "Compétence déjà acquise"
	if skill.stage > 0:
		var needed: int = balance.skill_stage_needs[skill.stage]
		if balance.learned_in(player, skill.stage - 1) < needed:
			return "Il faut d'abord %s" % (
				"une compétence de l'étage précédent" if needed == 1
				else "%d compétences de l'étage précédent" % needed
			)
	var lacking: int = balance.skill_costs[skill.stage] - player.skill_points
	if lacking > 0:
		return "Il manque %d point%s de compétence" % [lacking, "s" if lacking > 1 else ""]
	return ""


static func award(state: Match, player_id: int, points: int) -> void:
	state.players[player_id].skill_points += points
	state.emit_event(MatchEvent.create(POINTS_EARNED, {"points": points}), [player_id])


func order_types() -> Array[StringName]:
	return [CHOOSE, LEARN]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	var player: Player = state.players[player_id]
	if order.type == LEARN:
		var skill: Skill = Balance.skill_list.get(StringName(order.text))
		if skill == null:
			return "Compétence inconnue"
		return learn_refusal(state.balance, player, skill)
	if _specialty_of(order) not in Skill.SPECIALTIES[player.faction]:
		return "Cette spécialité n'est pas de votre camp"
	return "" if player.specialty == Skill.Specialty.NONE else "Votre spécialité est déjà choisie"


func apply_order(state: Match, player_id: int, order: Order) -> void:
	var player: Player = state.players[player_id]
	if order.type == CHOOSE:
		player.specialty = _specialty_of(order)
		return
	var skill: Skill = Balance.skill_list[StringName(order.text)]
	player.skill_points -= state.balance.skill_costs[skill.stage]
	_learn(state, player, skill)


func _specialty_of(order: Order) -> int:
	return Skill.Specialty.get(order.text, Skill.Specialty.NONE)


## Une coque plus solide gagne aussi ses points : un navire intact le reste.
func _learn(state: Match, player: Player, skill: Skill) -> void:
	var fleet: Array[Ship] = state.ships.values().filter(
		func(ship: Ship) -> bool: return ship.owner_id == player.id
	)
	for voyage: Voyage in state.voyages.values():
		if voyage.ship.owner_id == player.id:
			fleet.append(voyage.ship)
	for ship: Ship in fleet:
		ship.hull /= state.balance.ship_skill_factor(ship, &"hull")
	player.skills.append(skill.id)
	for ship: Ship in fleet:
		ship.hull *= state.balance.ship_skill_factor(ship, &"hull")
	state.apply_limits(player)
