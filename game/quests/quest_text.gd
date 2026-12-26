class_name QuestText
extends RefCounted
## Phrases qui disent ce qu'une quête demande et rapporte.


## `faction` : camp du joueur qui l'a reçue.
static func goal(quest: Quest, kind: QuestKind, faction: int) -> String:
	match kind.goal:
		QuestKind.Goal.PRODUCE:
			return "Fabriquez %d cargaisons de %s" % [
				quest.count, GoodsNames.NAMES[kind.goods].to_lower()
			]
		QuestKind.Goal.MUSTER:
			var text: String = "Réunissez %d unités de %s" % [
				quest.count, Soldiers.NAMES[faction].to_lower()
			]
			return text if quest.level == 1 else "%s de niveau %d" % [text, quest.level]
		QuestKind.Goal.WHALE:
			return "Chassez %d baleine%s" % [quest.count, "s" if quest.count > 1 else ""]
		QuestKind.Goal.INTERCEPT:
			return "Coulez ou abordez %d navire%s du convoi" % [
				quest.count, "s" if quest.count > 1 else ""
			]
		QuestKind.Goal.ESCORT:
			return "Faites arriver %d galion à votre port" % quest.count
		QuestKind.Goal.EXPORT:
			return "Exportez %d cargaisons de %s en Europe" % [
				quest.count, GoodsNames.NAMES[kind.goods].to_lower()
			]
	return ""


## « 1 point de compétence, 10 or et 25 points de score »
static func reward(kind: QuestKind, score: int) -> String:
	var parts: PackedStringArray = []
	if kind.skill_points > 0:
		parts.append("%d point%s de compétence" % [
			kind.skill_points, "s" if kind.skill_points > 1 else ""
		])
	for goods: int in kind.reward:
		parts.append(GoodsNames.counted(goods, kind.reward[goods]))
	parts.append("%d points de score" % score)
	return " et ".join([", ".join(parts.slice(0, -1)), parts[-1]])
