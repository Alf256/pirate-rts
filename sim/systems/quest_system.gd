class_name QuestSystem
extends GameSystem
## Quêtes : un voyageur en propose une dans un port du joueur, qui l'accepte ou non. Une
## fois le but atteint, la récompense arrive dans ce port, même au-delà de la limite de
## son stock. Rien ne presse, et rien n'attend une réponse. Les adversaires n'en savent
## rien.

const ACCEPT: StringName = &"accept_quest"
## Refuse une quête proposée, ou abandonne une quête en cours.
const DECLINE: StringName = &"decline_quest"
## Envoyés au joueur concerné.
const OFFERED: StringName = &"quest_offered"
const COMPLETED: StringName = &"quest_completed"
const FAILED: StringName = &"quest_failed"


static func accept_order(quest_id: int) -> Order:
	return Order.create(ACCEPT, [], Vector2.ZERO, quest_id)


static func decline_order(quest_id: int) -> Order:
	return Order.create(DECLINE, [], Vector2.ZERO, quest_id)


## Propose cette quête à un joueur qui n'en a pas de la même origine.
static func offer(state: Match, player: Player, quest: Quest, port: Port) -> void:
	quest.id = state.new_id()
	quest.port_id = port.id
	player.quests.append(quest)
	state.emit_event(MatchEvent.create(OFFERED, quest.to_dict()), [player.id])


## Fait avancer les quêtes en cours de ce joueur qui ont ce but.
static func advance(
	state: Match, player_id: int, goal: QuestKind.Goal, goods: int = Goods.NONE
) -> void:
	for quest: Quest in state.players[player_id].quests:
		var kind: QuestKind = state.balance.quest_kind(quest.kind_id)
		if quest.is_accepted and not quest.is_done() and kind.goal == goal and kind.goods == goods:
			quest.progress += 1


## Le but n'est plus possible : la quête part, et une autre viendra.
static func fail(state: Match, player: Player, quest: Quest) -> void:
	_close(state, player, quest)
	state.emit_event(MatchEvent.create(FAILED, quest.to_dict()), [player.id])


func setup(state: Match, _config: MatchConfig) -> void:
	for player: Player in state.players.values():
		player.quest_waits = {
			QuestKind.Origin.COLONY: state.balance.quest_first_wait,
			QuestKind.Origin.SEA: state.balance.sea_quest_first_wait,
		}


func order_types() -> Array[StringName]:
	return [ACCEPT, DECLINE]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	var quest: Quest = _find(state, player_id, order)
	if quest == null:
		return "Cette quête n'est plus proposée"
	return "Vous avez déjà accepté cette quête" if order.type == ACCEPT and quest.is_accepted else ""


func apply_order(state: Match, player_id: int, order: Order) -> void:
	var quest: Quest = _find(state, player_id, order)
	if order.type == ACCEPT:
		quest.is_accepted = true
		ConvoySystem.send(state, quest, player_id)
	else:
		_close(state, state.players[player_id], quest)


func tick(state: Match, delta: float) -> void:
	for player: Player in state.players.values():
		var ports: Array[Port] = state.ports_of(player.id)
		# Sans port, personne ne l'apporte ni ne la paie : elle attend le prochain.
		if ports.is_empty():
			continue
		for quest: Quest in player.quests.duplicate():
			_follow(state, player, quest, ports)
		for origin: QuestKind.Origin in player.quest_waits:
			if not player.has_quest_from(origin, state.balance):
				player.quest_waits[origin] -= delta
				if player.quest_waits[origin] <= 0.0:
					_offer_from(state, player, ports, origin)


func _find(state: Match, player_id: int, order: Order) -> Quest:
	for quest: Quest in state.players[player_id].quests:
		if quest.id == order.target_id:
			return quest
	return null


func _follow(state: Match, player: Player, quest: Quest, ports: Array[Port]) -> void:
	if ports.all(func(port: Port) -> bool: return port.id != quest.port_id):
		quest.port_id = _landing(ports).id
	if not quest.is_accepted:
		return
	var kind: QuestKind = state.balance.quest_kind(quest.kind_id)
	if kind.goal == QuestKind.Goal.MUSTER:
		quest.progress = mini(_mustered(state, player.id, quest.level), quest.count)
	if quest.is_done():
		_reward(state, player, quest, kind)


## Unités ordinaires de ce niveau au moins, à terre et en mer.
func _mustered(state: Match, player_id: int, level: int) -> int:
	return state.soldiers.values().filter(func(unit: Soldiers) -> bool:
		return (
			unit.owner_id == player_id and unit.level >= level
			and not SoldiersWeapon.is_special(unit.weapon)
		)
	).size()


func _reward(state: Match, player: Player, quest: Quest, kind: QuestKind) -> void:
	_close(state, player, quest)
	player.quests_done[kind.id] = player.quests_done.get(kind.id, 0) + 1
	for goods: int in kind.reward:
		for _load: int in kind.reward[goods]:
			state.ports[quest.port_id].add_goods(goods)
	SkillSystem.award(state, player.id, kind.skill_points)
	state.emit_event(MatchEvent.create(COMPLETED, quest.to_dict()), [player.id])


## La prochaine quête de la même origine se fait attendre.
static func _close(state: Match, player: Player, quest: Quest) -> void:
	player.quests.erase(quest)
	var spread: float = state.balance.quest_wait_spread
	player.quest_waits[state.balance.quest_kind(quest.kind_id).origin] = (
		state.balance.quest_wait + randf_range(-spread, spread)
	)


func _offer_from(
	state: Match, player: Player, ports: Array[Port], origin: QuestKind.Origin
) -> void:
	var choices: Array[Quest] = []
	for kind: QuestKind in state.balance.quests:
		if kind.origin == origin and player.faction in kind.factions:
			var quest: Quest = kind.quest_after(
				player.quests_done.get(kind.id, 0), state.balance.soldiers_highest_level()
			)
			if quest != null:
				choices.append(quest)
	if not choices.is_empty():
		offer(state, player, choices.pick_random() as Quest, _landing(ports))


## Un voyageur débarque de préférence au comptoir commercial.
func _landing(ports: Array[Port]) -> Port:
	for port: Port in ports:
		if port.has_building(Building.TRADING_POST):
			return port
	return ports[0]
