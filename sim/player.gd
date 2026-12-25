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
## Une valeur de `Skill.Specialty`, points de compétence à dépenser et compétences
## acquises. Connus de lui seul.
var specialty: int = Skill.Specialty.NONE
var skill_points: int = 0
var skills: Array[int] = []

# Reste chez l'hôte :
## Dernière attaque à terre dont il a été prévenu.
var alert_time: float = -INF
var alert_position: Vector2


func to_dict() -> Dictionary:
	return {
		"id": id,
		"faction": faction,
		"score": score,
		"max_ships": max_ships,
		"max_ports": max_ports,
		"is_absent": is_absent,
		"free_recruits": free_recruits,
		"specialty": specialty,
		"skill_points": skill_points,
		"skills": PackedInt64Array(skills),
	}


## Pour la copie envoyée à un autre joueur. Une place de navire de plus trahirait une
## compétence.
func hide_secrets(balance: Balance) -> void:
	free_recruits = 0
	specialty = Skill.Specialty.NONE
	skill_points = 0
	skills = []
	max_ships = balance.tier_for(score).max_ships


static func from_dict(data: Dictionary) -> Player:
	var player := Player.new()
	player.id = data["id"]
	player.faction = data["faction"]
	player.score = data["score"]
	player.max_ships = data["max_ships"]
	player.max_ports = data["max_ports"]
	player.is_absent = data["is_absent"]
	player.free_recruits = data["free_recruits"]
	player.specialty = data["specialty"]
	player.skill_points = data["skill_points"]
	player.skills.assign(Array(data["skills"] as PackedInt64Array))
	return player
