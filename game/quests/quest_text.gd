class_name QuestText
extends RefCounted
## Phrases qui disent ce qu'une quête demande et rapporte.


## `faction` : camp du joueur qui l'a reçue.
static func goal(quest: Quest, kind: QuestKind, faction: int) -> String:
	match kind.goal:
		QuestKind.Goal.PRODUCE:
			return "Fabrique %d cargaisons de %s" % [
				quest.count, GoodsNames.NAMES[kind.goods].to_lower()
			]
		QuestKind.Goal.MUSTER:
			var text: String = "Réunis %d unités de %s" % [
				quest.count, Soldiers.NAMES[faction].to_lower()
			]
			return text if quest.level == 1 else "%s de niveau %d" % [text, quest.level]
		QuestKind.Goal.WHALE:
			return "Chasse %d baleine%s" % [quest.count, "s" if quest.count > 1 else ""]
		QuestKind.Goal.INTERCEPT:
			return "Coule ou aborde %d navire%s du convoi" % [
				quest.count, "s" if quest.count > 1 else ""
			]
		QuestKind.Goal.ESCORT:
			return "Fais arriver %d galion à ton port" % quest.count
		QuestKind.Goal.EXPORT:
			return "Exporte %d cargaisons de %s en Europe" % [
				quest.count, GoodsNames.NAMES[kind.goods].to_lower()
			]
	return ""


## « 1 point de compétence et 10 or »
static func reward(kind: QuestKind) -> String:
	var parts: PackedStringArray = []
	if kind.skill_points > 0:
		parts.append("%d point%s de compétence" % [
			kind.skill_points, "s" if kind.skill_points > 1 else ""
		])
	for goods: int in kind.reward:
		parts.append(GoodsNames.counted(goods, kind.reward[goods]))
	return " et ".join(parts)
