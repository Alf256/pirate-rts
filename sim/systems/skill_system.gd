class_name SkillSystem
extends GameSystem
## Choix d'une spécialité, puis achat de ses compétences avec des points de compétence.
## Un choix est définitif. Les adversaires n'en savent rien.

## Un ordre par spécialité et par compétence. Les mettre dans la cible les ferait prendre
## pour un navire.
const SPECIALTY_ORDERS: Dictionary[int, StringName] = {
	Skill.Specialty.MILITARY: &"choose_military",
	Skill.Specialty.NAVAL: &"choose_naval",
	Skill.Specialty.ECONOMIC: &"choose_economic",
}
const ORDERS: Dictionary[int, StringName] = {
	Skill.FORCED_MARCH: &"learn_forced_march",
	Skill.STEADY_PAY: &"learn_steady_pay",
	Skill.RAMPARTS: &"learn_ramparts",
	Skill.VOLLEY_FIRE: &"learn_volley_fire",
	Skill.VETERANS: &"learn_veterans",
	Skill.SIEGE: &"learn_siege",
	Skill.GRAND_ARMY: &"learn_grand_army",
	Skill.ELITE: &"learn_elite",
	Skill.FAIR_WIND: &"learn_fair_wind",
	Skill.CARPENTERS: &"learn_carpenters",
	Skill.DRY_DOCKS: &"learn_dry_docks",
	Skill.GUNNERS: &"learn_gunners",
	Skill.SOLID_OAK: &"learn_solid_oak",
	Skill.HANDLING: &"learn_handling",
	Skill.ADMIRALTY: &"learn_admiralty",
	Skill.SPYGLASS: &"learn_spyglass",
	Skill.GOOD_HARVESTS: &"learn_good_harvests",
	Skill.FULL_STORES: &"learn_full_stores",
	Skill.GOOD_ROADS: &"learn_good_roads",
	Skill.WORKSHOPS: &"learn_workshops",
	Skill.TRADE: &"learn_trade",
	Skill.FOREMEN: &"learn_foremen",
	Skill.THRIVING_COLONY: &"learn_thriving_colony",
	Skill.EAST_INDIA_COMPANY: &"learn_east_india_company",
}
## Envoyé au joueur qui gagne des points de compétence.
const POINTS_EARNED: StringName = &"skill_points_earned"


static func specialty_order(specialty: int) -> Order:
	return Order.create(SPECIALTY_ORDERS[specialty])


static func learn_order(skill: int) -> Order:
	return Order.create(ORDERS[skill])


## Pourquoi ce joueur ne peut pas acquérir cette compétence, ou "".
static func learn_refusal(balance: Balance, player: Player, skill: int) -> String:
	if player.specialty == Skill.Specialty.NONE:
		return "Choisissez d'abord une spécialité"
	if Skill.specialty_of(skill) != player.specialty:
		return "Cette compétence appartient à une autre spécialité"
	if skill in player.skills:
		return "Compétence déjà acquise"
	var stage: int = Skill.stage_of(skill)
	if stage > 0:
		var needed: int = balance.skill_stage_needs[stage]
		if Skill.learned_in(player, stage - 1) < needed:
			return "Il faut d'abord %s" % (
				"une compétence de l'étage précédent" if needed == 1
				else "%d compétences de l'étage précédent" % needed
			)
	var lacking: int = balance.skill_costs[stage] - player.skill_points
	if lacking > 0:
		return "Il manque %d point%s de compétence" % [lacking, "s" if lacking > 1 else ""]
	return ""


static func award(state: Match, player_id: int, points: int) -> void:
	state.players[player_id].skill_points += points
	state.emit_event(MatchEvent.create(POINTS_EARNED, {"points": points}), [player_id])


func order_types() -> Array[StringName]:
	var types: Array[StringName] = SPECIALTY_ORDERS.values()
	types.append_array(ORDERS.values())
	return types


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	var player: Player = state.players[player_id]
	if order.type in SPECIALTY_ORDERS.values():
		return "" if player.specialty == Skill.Specialty.NONE else "Votre spécialité est déjà choisie"
	return learn_refusal(state.balance, player, ORDERS.find_key(order.type) as int)


func apply_order(state: Match, player_id: int, order: Order) -> void:
	var player: Player = state.players[player_id]
	if order.type in SPECIALTY_ORDERS.values():
		player.specialty = SPECIALTY_ORDERS.find_key(order.type)
		return
	var skill: int = ORDERS.find_key(order.type)
	player.skill_points -= state.balance.skill_costs[Skill.stage_of(skill)]
	_learn(state, player, skill)


## Une coque plus solide gagne aussi ses points : un navire intact le reste.
func _learn(state: Match, player: Player, skill: int) -> void:
	var before: float = state.balance.skill_factor(player.id, &"hull")
	player.skills.append(skill)
	var growth: float = state.balance.skill_factor(player.id, &"hull") / before
	for ship: Ship in state.ships.values():
		if ship.owner_id == player.id:
			ship.hull *= growth
	for voyage: Voyage in state.voyages.values():
		if voyage.ship.owner_id == player.id:
			voyage.ship.hull *= growth
	state.apply_limits(player)
