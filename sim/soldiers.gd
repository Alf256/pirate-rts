class_name Soldiers
extends RefCounted
## Groupe de soldats, qui agit comme une seule unité. Chaque camp en a deux
## sortes : l'ordinaire, et une spéciale que désigne son arme.
## Un guerrier perroquet et un dresseur, eux, sont seuls.
## Il marche sur les îles et prend un navire pour passer de l'une à l'autre.

const NAMES: Dictionary[int, String] = {
	Faction.ENGLISH: "Fusiliers",
	Faction.FRENCH: "Mousquetaires",
	Faction.SPANISH: "Conquistadors",
	Faction.PIRATE: "Boucaniers",
	Faction.ISLANDER: "Guerriers perroquet",
}

## Unités spéciales, par arme.
const SPECIAL_NAMES: Dictionary[int, String] = {
	SoldiersWeapon.CANNON: "Canonniers",
	SoldiersWeapon.PIKE: "Piquiers",
	SoldiersWeapon.POWDER_BARREL: "Artificiers",
	SoldiersWeapon.WAR_CLUB: "Guerriers perroquet",
	SoldiersWeapon.MARMOSETS: "Dresseurs de ouistitis",
}

## Le singulier de ceux qui ne perdent pas seulement leur dernière lettre.
const SINGULARS: Dictionary[int, String] = {
	SoldiersWeapon.WAR_CLUB: "guerrier perroquet",
	SoldiersWeapon.MARMOSETS: "dresseur de ouistitis",
}

var id: int
var owner_id: int
## Camp dont ils ont la tenue. Des déserteurs gardent la leur. Visible par tous.
var faction: int
## À bord, celle du navire.
var position: Vector2
## Soldats encore en vie. Visible par tous.
var count: int
## Arme portée, une valeur de `SoldiersWeapon`, et niveau, à partir de 1. Visibles par
## tous.
var weapon: int = SoldiersWeapon.MUSKET
var level: int = 1
## Ouistitis restés avec leur dresseur. Visible par tous.
var marmosets: int = 0
## Cargaisons volées qu'il porte. Connues du propriétaire seul.
var loot: Array[int] = []
## Tireurs forcés de se battre au corps à corps. Visible par tous.
var is_hand_to_hand: bool = false
## Secondes de pelle qui restent, ou 0, et vers où ils se tournent. Visibles par tous.
var dig_time: float = 0.0
var dig_way := Vector2.RIGHT
## Part de leur corps que cache le sol, de 0 à 1. Connue du propriétaire seul.
var cover: float = 0.0
## Connue du propriétaire seul.
var experience: int = 0
## Navire qui les porte, ou 0 à terre. Visible par tous ceux qui voient ce navire.
var ship_id: int = 0
## Là où ils vont. Connue du propriétaire seul.
var has_destination: bool = false
var destination: Vector2
## Navire où embarquer à l'arrivée, ou 0. Connu du propriétaire seul.
var boarding_ship_id: int = 0
## Ennemi à poursuivre, choisi par le joueur, ou 0. Connu du propriétaire seul, comme
## tout ce qui suit.
var target_id: int = 0
var target_position: Vector2
## Vrai s'ils attendent des renforts près d'une caserne, ou s'y rendent.
var is_refilling: bool = false
## Vrai s'ils viennent de tirer.
var is_fighting: bool = false

# Reste chez l'hôte :
## Vrai s'ils courent jusqu'au bout de l'ordre en cours.
var is_running: bool = false
## Colonie qui les a recrutés, ou 0.
var home_port_id: int = 0
## Étapes restantes, et obstacles connus quand elles ont été calculées.
var route: Array[Vector2] = []
var known_obstacles: PackedVector3Array = []
## Secondes avant la prochaine salve.
var reload: float = 0.0
## Part du prochain soldat à tomber.
var wounds: float = 0.0
## Secondes avant l'arrivée du prochain renfort, déjà payé, ou 0.
var refill_time_left: float = 0.0
## Renforts déjà payés, en plus de celui qui arrive.
var paid_refills: int = 0
## Port qu'ils ne peuvent pas prendre, et dont le joueur sait déjà pourquoi, ou 0.
var refused_port_id: int = 0


func is_aboard() -> bool:
	return ship_id != 0


## Abandonne tous les ordres.
func stop() -> void:
	halt()
	boarding_ship_id = 0
	target_id = 0
	is_refilling = false
	is_running = false
	dig_time = 0.0


## Cesse de marcher, sans oublier pourquoi.
func halt() -> void:
	has_destination = false
	route.clear()


func is_digging() -> bool:
	return dig_time > 0.0


func gain_experience(balance: Balance, points: int) -> void:
	experience += points
	level = Balance.level_for(experience, balance.soldiers_level_experience)


static func name_of(faction: int, p_weapon: int) -> String:
	return SPECIAL_NAMES.get(p_weapon, NAMES[faction])


## « 6 mousquetaires »
static func describe(p_count: int, faction: int, p_weapon: int = SoldiersWeapon.MUSKET) -> String:
	var name: String = name_of(faction, p_weapon).to_lower()
	return "%d %s" % [
		p_count, name if p_count > 1 else SINGULARS.get(p_weapon, name.trim_suffix("s"))
	]


## Un adversaire ne sait pas où ils vont.
func to_dict(for_owner: bool) -> Dictionary:
	var data: Dictionary = {
		"id": id, "owner_id": owner_id, "faction": faction, "position": position, "count": count,
		"ship_id": ship_id, "weapon": weapon, "level": level, "marmosets": marmosets,
		"is_hand_to_hand": is_hand_to_hand, "dig_time": dig_time, "dig_way": dig_way,
	}
	if not for_owner:
		return data
	data["experience"] = experience
	data["loot"] = loot.duplicate()
	data["cover"] = cover
	data["is_refilling"] = is_refilling
	data["is_fighting"] = is_fighting or reload > 0.0
	if has_destination:
		data["destination"] = destination
		data["boarding_ship_id"] = boarding_ship_id
	if target_id != 0:
		data["target_id"] = target_id
		data["target_position"] = target_position
	return data


static func from_dict(data: Dictionary) -> Soldiers:
	var soldiers := Soldiers.new()
	soldiers.id = data["id"]
	soldiers.owner_id = data["owner_id"]
	soldiers.faction = data["faction"]
	soldiers.position = data["position"]
	soldiers.count = data["count"]
	soldiers.ship_id = data["ship_id"]
	soldiers.weapon = data["weapon"]
	soldiers.level = data["level"]
	soldiers.marmosets = data["marmosets"]
	soldiers.loot.assign(data.get("loot", []) as Array)
	soldiers.is_hand_to_hand = data["is_hand_to_hand"]
	soldiers.dig_time = data["dig_time"]
	soldiers.dig_way = data["dig_way"]
	soldiers.cover = data.get("cover", 0.0)
	soldiers.experience = data.get("experience", 0)
	soldiers.has_destination = data.has("destination")
	if soldiers.has_destination:
		soldiers.destination = data["destination"]
	soldiers.boarding_ship_id = data.get("boarding_ship_id", 0)
	soldiers.target_id = data.get("target_id", 0)
	soldiers.target_position = data.get("target_position", Vector2.ZERO)
	soldiers.is_refilling = data.get("is_refilling", false)
	soldiers.is_fighting = data.get("is_fighting", false)
	return soldiers
