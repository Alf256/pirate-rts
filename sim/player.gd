class_name Player
extends RefCounted

var id: int
var faction: int
## Se modifie uniquement par Match.add_score, qui met les limites à jour.
var score: int = 0
var max_ships: int
var max_ports: int
## Joueur déconnecté, qui peut encore revenir.
var is_absent: bool = false

## Recrues gagnées à l'abordage, à prendre dans une taverne. Connues de lui seul.
var free_recruits: int = 0
## Réservé aux Indigènes, et connu de lui seul. Ses ports le partagent.
var happiness := Happiness.new()
## De même. Celle des autres camps reste vide.
var troop := Troop.new()
## Une valeur de `Skill.Specialty`, points de compétence à dépenser et compétences
## acquises. Connus de lui seul.
var specialty: int = Skill.Specialty.NONE
var skill_points: int = 0
var skills: Array[StringName] = []
## Quêtes proposées ou en cours. Connues de lui seul.
var quests: Array[Quest] = []

# Reste chez l'hôte :
## Heure de la prochaine quête, par `QuestKind.Origin`, et combien de fois chaque sorte de
## quête a été finie.
var quest_times: Dictionary[int, float] = {}
var quests_done: Dictionary[StringName, int] = {}
## Secondes avant les prochains déserteurs.
var deserters_wait: float = 0.0
## Secondes avant la prochaine relique, et place de la dernière.
var relic_wait: float = 0.0
var last_relic: Vector2 = Vector2.INF
## Ressource de ses derniers voyages en Europe, et combien de suite n'ont vendu qu'elle.
var last_export: int = Goods.NONE
var export_streak: int = 0
## Dernière attaque à terre dont il a été prévenu.
var alert_time: float = -INF
var alert_position: Vector2


func has_quest_from(origin: QuestKind.Origin, balance: Balance) -> bool:
	return quests.any(func(quest: Quest) -> bool:
		return balance.quest_kind(quest.kind_id).origin == origin
	)


func to_dict() -> Dictionary:
	return {
		"id": id,
		"faction": faction,
		"score": score,
		"max_ships": max_ships,
		"max_ports": max_ports,
		"is_absent": is_absent,
		"free_recruits": free_recruits,
		"happiness": happiness.to_dict(),
		"troop": troop.to_dict(),
		"specialty": specialty,
		"skill_points": skill_points,
		"skills": PackedStringArray(skills),
		"quests": quests.map(func(quest: Quest) -> Dictionary: return quest.to_dict()),
	}


## Pour la copie envoyée à un autre joueur. Une place de navire de plus trahirait une
## compétence.
func hide_secrets(balance: Balance) -> void:
	free_recruits = 0
	happiness = Happiness.new()
	troop = Troop.new()
	specialty = Skill.Specialty.NONE
	skill_points = 0
	skills = []
	quests = []
	max_ships = balance.tier_for(score).max_ships + balance.starting_fleet_of(faction).size()


static func from_dict(data: Dictionary) -> Player:
	var player := Player.new()
	player.id = data["id"]
	player.faction = data["faction"]
	player.score = data["score"]
	player.max_ships = data["max_ships"]
	player.max_ports = data["max_ports"]
	player.is_absent = data["is_absent"]
	player.free_recruits = data["free_recruits"]
	player.happiness = Happiness.from_dict(data["happiness"] as Dictionary)
	player.troop = Troop.from_dict(data["troop"] as Dictionary)
	player.specialty = data["specialty"]
	player.skill_points = data["skill_points"]
	player.skills.assign(Array(data["skills"] as PackedStringArray))
	player.quests.assign((data["quests"] as Array).map(Quest.from_dict))
	return player
