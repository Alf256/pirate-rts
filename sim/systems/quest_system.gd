class_name QuestSystem
extends GameSystem
## Quêtes : un voyageur en propose une pour une colonie du joueur, qui l'accepte ou non. Une
## fois le but atteint, la récompense arrive dans cette colonie, même au-delà de la limite de
## son stock. Rien ne presse, et rien n'attend une réponse. Les adversaires n'en savent
## rien.

const ACCEPT: StringName = &"accept_quest"
## Refuse une quête proposée, ou abandonne une quête en cours.
const DECLINE: StringName = &"decline_quest"
## Envoyés au joueur concerné.
const OFFERED: StringName = &"quest_offered"
const COMPLETED: StringName = &"quest_completed"
const FAILED: StringName = &"quest_failed"
## Sa colonie est perdue : elle passe à une autre, ou attend s'il n'en reste aucune.
const MOVED: StringName = &"quest_moved"
const WAITING: StringName = &"quest_waiting"

## Tirages au plus pour éloigner les deux quêtes d'une même tranche.
const MAX_TRIES: int = 20


static func accept_order(quest_id: int) -> Order:
	return Order.create(ACCEPT, [], Vector2.ZERO, quest_id)


static func decline_order(quest_id: int) -> Order:
	return Order.create(DECLINE, [], Vector2.ZERO, quest_id)


## Propose cette quête à un joueur qui n'en a pas de la même origine.
static func offer(state: Match, player: Player, quest: Quest, port: Port) -> void:
	quest.id = state.new_id()
	quest.port_id = port.id
	player.quests.append(quest)
	_tell(state, player, OFFERED, quest)


## Fait avancer les quêtes en cours de ce joueur qui ont ce but. `port_id` : la colonie où
## cela s'est fait, et seule sa quête avance ; 0 pour ce qui se fait en mer.
static func advance(
	state: Match, player_id: int, goal: QuestKind.Goal, goods: int = Goods.NONE,
	port_id: int = 0
) -> void:
	for quest: Quest in state.players[player_id].quests:
		var kind: QuestKind = state.balance.quest_kind(quest.kind_id)
		if port_id != 0 and quest.port_id != port_id:
			continue
		if quest.is_accepted and not quest.is_done() and kind.goal == goal and kind.goods == goods:
			quest.progress += 1


## Le but n'est plus possible : la quête part, et une autre viendra.
static func fail(state: Match, player: Player, quest: Quest) -> void:
	player.quests.erase(quest)
	_tell(state, player, FAILED, quest)


func setup(state: Match, _config: MatchConfig) -> void:
	for player: Player in state.players.values():
		for origin: QuestKind.Origin in QuestKind.Origin.values():
			_plan(state, player, origin, 0)


func order_types() -> Array[StringName]:
	return [ACCEPT, DECLINE]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	var quest: Quest = _find(state, player_id, order)
	if quest == null:
		return "Cette quête n'est plus proposée"
	if order.type == ACCEPT and quest.is_accepted:
		return "Vous avez déjà accepté cette quête"
	return "Cette quête attend votre prochaine colonie" if (
		order.type == ACCEPT and quest.port_id == 0
	) else ""


func apply_order(state: Match, player_id: int, order: Order) -> void:
	var quest: Quest = _find(state, player_id, order)
	if order.type == ACCEPT:
		quest.is_accepted = true
		ConvoySystem.send(state, quest, player_id)
	else:
		state.players[player_id].quests.erase(quest)


func tick(state: Match, delta: float) -> void:
	for player: Player in state.players.values():
		var ports: Array[Port] = state.ports_of(player.id)
		# Sans port, personne ne l'apporte ni ne la paie : elle attend le prochain.
		if ports.is_empty():
			_wait(state, player)
			continue
		for quest: Quest in player.quests.duplicate():
			_follow(state, player, quest, ports)
		for origin: QuestKind.Origin in player.quest_times:
			if state.time < player.quest_times[origin]:
				continue
			# Celle d'avant n'est pas finie : la suivante arrive dès qu'elle l'est.
			if not player.has_quest_from(origin, state.balance):
				_offer_from(state, player, ports, origin)
				# À l'heure, elle compte pour la tranche de son tirage, même si ce pas en sort.
				var due: float = player.quest_times[origin]
				var counted: float = state.time if state.time - due > delta else due
				_plan(state, player, origin, floori(counted / state.balance.quest_slice) + 1)


## Tire l'heure de la quête de cette tranche.
func _plan(state: Match, player: Player, origin: QuestKind.Origin, slice: int) -> void:
	var balance: Balance = state.balance
	var from: float = maxf(slice * balance.quest_slice, balance.quest_earliest)
	var to: float = (slice + 1) * balance.quest_slice
	player.quest_times[origin] = from
	if from >= to:
		return
	for _try: int in MAX_TRIES:
		player.quest_times[origin] = randf_range(from, to)
		if player.quest_times.keys().all(func(other: int) -> bool:
			return other == origin or (
				absf(player.quest_times[other] - player.quest_times[origin]) >= balance.quest_gap
			)
		):
			return


func _find(state: Match, player_id: int, order: Order) -> Quest:
	for quest: Quest in state.players[player_id].quests:
		if quest.id == order.target_id:
			return quest
	return null


func _follow(state: Match, player: Player, quest: Quest, ports: Array[Port]) -> void:
	if ports.all(func(port: Port) -> bool: return port.id != quest.port_id):
		quest.port_id = _landing(ports).id
		_tell(state, player, MOVED, quest)
	if not quest.is_accepted:
		return
	var kind: QuestKind = state.balance.quest_kind(quest.kind_id)
	if kind.goal == QuestKind.Goal.MUSTER:
		quest.progress = mini(_mustered(state, player.id, quest), quest.count)
	if quest.is_done():
		_reward(state, player, quest, kind)


func _wait(state: Match, player: Player) -> void:
	for quest: Quest in player.quests:
		if quest.port_id != 0:
			quest.port_id = 0
			_tell(state, player, WAITING, quest)


static func _tell(state: Match, player: Player, type: StringName, quest: Quest) -> void:
	var data: Dictionary = quest.to_dict()
	data["port_name"] = state.ports[quest.port_id].port_name if quest.port_id != 0 else ""
	state.emit_event(MatchEvent.create(type, data), [player.id])


## Unités ordinaires recrutées dans la colonie de la quête, du niveau demandé au moins, à
## terre et en mer.
func _mustered(state: Match, player_id: int, quest: Quest) -> int:
	return state.soldiers.values().filter(func(unit: Soldiers) -> bool:
		return (
			unit.owner_id == player_id and unit.home_port_id == quest.port_id
			and unit.level >= quest.level
			and not SoldiersWeapon.is_special(unit.weapon)
		)
	).size()


func _reward(state: Match, player: Player, quest: Quest, kind: QuestKind) -> void:
	player.quests.erase(quest)
	player.quests_done[kind.id] = player.quests_done.get(kind.id, 0) + 1
	for goods: int in kind.reward:
		for _load: int in kind.reward[goods]:
			state.ports[quest.port_id].add_goods(goods)
	SkillSystem.award(state, player.id, kind.skill_points)
	var data: Dictionary = quest.to_dict()
	data["points"] = state.balance.quest_points
	data["position"] = state.ports[quest.port_id].position
	state.emit_event(MatchEvent.create(COMPLETED, data), [player.id])
	state.add_score(player.id, state.balance.quest_points)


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
