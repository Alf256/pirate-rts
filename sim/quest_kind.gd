class_name QuestKind
extends RefCounted
## Une sorte de quête : qui peut la recevoir, ce qu'elle demande et ce qu'elle rapporte.
## Toutes sont dans `Balance.quests`, où en ajouter une ne demande qu'une entrée de plus.

## D'où elle vient. Un joueur a une seule quête de chaque origine à la fois.
enum Origin { COLONY, SEA }
## PRODUCE : fabriquer `count` cargaisons de `goods` dans la colonie de la quête.
## MUSTER : avoir `count` unités de soldats ordinaires recrutées dans cette colonie, celles
## déjà formées comprises. WHALE : prendre `count` baleines.
## INTERCEPT : couler ou aborder `count` navires d'un convoi. ESCORT : voir un galion
## arriver au port. EXPORT : exporter `count` cargaisons de `goods`.
enum Goal { PRODUCE, MUSTER, WHALE, INTERCEPT, ESCORT, EXPORT }

var id: StringName
var origin: Origin = Origin.COLONY
## Camps à qui elle se propose.
var factions: Array[int] = []
var title: String
## Ce que dit le voyageur qui l'apporte.
var story: String
var goal: Goal
var goods: int = Goods.NONE
var count: int = 1
## Ce que le but gagne à chaque retour : autant de plus à faire ou, pour MUSTER, autant de
## niveaux de plus. 0 : une quête de la colonie ne revient pas, une quête maritime revient
## telle quelle.
var growth: int = 0
var skill_points: int = 0
var reward: Dictionary[int, int] = {}


static func create(
	p_id: StringName, p_factions: Array[int], p_title: String, p_story: String, p_goal: Goal,
	p_count: int, p_growth: int, p_skill_points: int, p_reward: Dictionary[int, int],
	p_goods: int = Goods.NONE, p_origin: Origin = Origin.COLONY
) -> QuestKind:
	var kind := QuestKind.new()
	kind.id = p_id
	kind.factions = p_factions
	kind.title = p_title
	kind.story = p_story
	kind.goal = p_goal
	kind.count = p_count
	kind.growth = p_growth
	kind.skill_points = p_skill_points
	kind.reward = p_reward
	kind.goods = p_goods
	kind.origin = p_origin
	return kind


## La quête pour un joueur qui l'a déjà finie `times` fois, ou null si elle ne revient plus.
func quest_after(times: int, highest_level: int) -> Quest:
	if times > 0 and growth == 0 and origin == Origin.COLONY:
		return null
	var quest := Quest.new()
	quest.kind_id = id
	quest.count = count
	if goal == Goal.MUSTER:
		quest.level = 1 + growth * times
	else:
		quest.count += growth * times
	return quest if quest.level <= highest_level else null
